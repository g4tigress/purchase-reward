//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract PurchaseReward {
    address public owner;

    uint256 public fullPriceMinimum = 0.02 ether;
    uint256 public discountedPriceMinimum = 0.05 ether;

    uint256 public fullPriceRewardPercentage = 10;
    uint256 public discountedPriceRewardPercentage = 5;

    uint256 public nextProductId = 1;
    uint256 public nextPurchaseId = 1;
    uint256 public nextRewardId = 1;
    /// @dev Tracks ETH reserved for created but unclaimed cashback rewards.
    uint256 public reservedRewardFunds;

    enum ProductList {
        Clothes,
        Shoes,
        Bags,
        Necklace
    }

    struct Product {
        string name;
        uint256 id;
        uint256 price;
        uint256 stock;
        bool isOnDiscount;
        ProductList category;
    }

    struct Purchase {
        uint256 productId;
        address customer;
        uint256 quantity;
        uint256 purchaseId;
        uint256 timeOfPurchase;
        uint256 totalAmountSpent;
        /// @dev Stores the product's discount status at the time of purchase.
        bool wasOnDiscount;
    }

    struct RewardRequest {
        uint256 rewardId;
        uint256 purchaseId;
        uint256 cashbackAmount;
        bool claimed;
    }

    mapping(uint256 => Product) public products;
    mapping(uint256 => Purchase) public purchases;
    mapping(uint256 => RewardRequest) public rewardRequests;
    mapping(uint256 => bool) public cashbackRequested;

    event ProductAdded(string name, uint256 price, uint256 productId, bool isOnDiscount);
    event ProductPurchased(string name, uint256 productId, uint256 quantity, bool isOnDiscount);
    event ProductPriceUpdated(string name, uint256 productId, uint256 oldPrice, uint256 newPrice);
    event ProductOutOfStock(string name, uint256 productId);
    event ProductDiscountUpdated(string name, uint256 productId, bool isOnDiscount);
    event RewardRequested(address customer, uint256 purchaseId, uint256 cashbackAmount);
    event RewardClaimed(address customer, uint256 rewardId, uint256 cashbackAmount);
    event ContractFunded(address funder, uint256 amount);
    event FundsWithdrawn(address withdrawer, uint256 amount);
    event ProductRestocked(uint256 productId, uint256 amountAdded, uint256 newTotalStock);
    event RewardRulesUpdated(
        uint256 fullPriceMinimum,
        uint256 discountedPriceMinimum,
        uint256 fullPriceRewardPercentage,
        uint256 discountedPriceRewardPercentage
    );

    constructor() {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "only the owner can call this function");
        _;
    }

    /// @notice Adds a new product and its details to the store
    function addProduct(string memory name, uint256 price, uint256 stock, bool isOnDiscount, ProductList category)
        public
        onlyOwner
    {
        require(bytes(name).length > 0, "product name cannot be empty");
        require(price > 0, "product price cannot be set to zero");
        require(stock > 0, "stock amount cannot be zero");
        Product memory newProduct; //create a temporary product
        newProduct.name = name; // copy function parameter into the struct
        newProduct.id = nextProductId; //product id
        newProduct.price = price;
        newProduct.stock = stock;
        newProduct.isOnDiscount = isOnDiscount;
        newProduct.category = category;

        products[nextProductId] = newProduct; //permanently save the product in mapping
        emit ProductAdded(newProduct.name, newProduct.price, newProduct.id, newProduct.isOnDiscount);

        nextProductId++; //increase the next productid by 1
    }

    /// @notice Updates the price of an existing product.
    function updatePrice(uint256 productId, uint256 newPrice) public onlyOwner {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        require(newPrice > 0, "new price cannot be zero");
        require(newPrice != product.price, "price already set");
        uint256 oldPrice = product.price;
        product.price = newPrice;

        emit ProductPriceUpdated(product.name, product.id, oldPrice, newPrice);
    }

    /// @notice Increases or adds to the stock of an existing product.
    function restockProduct(uint256 productId, uint256 stockToAdd) public onlyOwner {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        require(stockToAdd > 0, "stock amount cannot be zero");
        product.stock += stockToAdd;
        emit ProductRestocked(product.id, stockToAdd, product.stock);
    }

    /// @notice Changes the discount status of an existing product.
    function updateDiscount(uint256 productId, bool isOnDiscount) public onlyOwner {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        require(product.isOnDiscount != isOnDiscount, "discount status already set");
        product.isOnDiscount = isOnDiscount;
        emit ProductDiscountUpdated(product.name, product.id, product.isOnDiscount);
    }

    /// @notice Allows customers to purchase a product with the required ETH, reduces stock, and records the purchase.
    function buyProduct(uint256 productId, uint256 productQuantity) public payable {
        Product storage product = products[productId];

        // Validate product, quantity, stock, and payment
        require(product.id != 0, "product does not exist");
        require(productQuantity > 0, "quantity must be greater than zero");
        require(product.stock >= productQuantity, "insufficient stock");
        require(msg.value == product.price * productQuantity, "incorrect payment amount");

        // Reduce stock
        product.stock -= productQuantity;
        if (product.stock == 0) {
            emit ProductOutOfStock(product.name, product.id);
        }

        // Create purchase
        Purchase memory newPurchase;
        newPurchase.purchaseId = nextPurchaseId;
        newPurchase.productId = productId;
        newPurchase.customer = msg.sender;
        newPurchase.quantity = productQuantity;
        newPurchase.timeOfPurchase = block.timestamp;
        newPurchase.wasOnDiscount = product.isOnDiscount;

        // Record amount paid
        newPurchase.totalAmountSpent = msg.value;

        // Save purchase
        purchases[nextPurchaseId] = newPurchase;

        // Emit purchase event
        emit ProductPurchased(product.name, product.id, productQuantity, product.isOnDiscount);

        // Prepare the next purchase ID
        nextPurchaseId++;
    }

    /// @notice Creates a cashback reward for an eligible purchase and reserves the required ETH.
    function requestCashback(uint256 purchaseId) public {
        // Validate purchase and ownership
        Purchase storage purchase = purchases[purchaseId];
        require(purchase.purchaseId != 0, "purchase does not exist");
        require(msg.sender == purchase.customer, "not purchase owner");
        require(!cashbackRequested[purchaseId], "cashback already requested");
        // Determine eligibility and reward percentage
        uint256 rewardPercentage;
        if (purchase.wasOnDiscount) {
            require(purchase.totalAmountSpent >= discountedPriceMinimum, "not eligible for cashback");
            rewardPercentage = discountedPriceRewardPercentage;
        } else {
            require(purchase.totalAmountSpent >= fullPriceMinimum, "not eligible for cashback");
            rewardPercentage = fullPriceRewardPercentage;
        }
        // Calculate cashback amount
        uint256 cashbackAmount = purchase.totalAmountSpent * rewardPercentage / 100;
        // Ensure enough unreserved ETH is available
        require(address(this).balance - reservedRewardFunds >= cashbackAmount, "insufficient funds to reserve reward");
        // Create and save reward request
        RewardRequest memory newRewardRequest;
        newRewardRequest.rewardId = nextRewardId;
        newRewardRequest.purchaseId = purchaseId;
        newRewardRequest.cashbackAmount = cashbackAmount;
        newRewardRequest.claimed = false;
        rewardRequests[nextRewardId] = newRewardRequest;
        // Reserve the cashback amount
        reservedRewardFunds += cashbackAmount;
        // Prevent another cashback request for this purchase
        cashbackRequested[purchaseId] = true;
        emit RewardRequested(msg.sender, purchaseId, cashbackAmount);
        // Prepare the next reward ID
        nextRewardId++;
    }

    /// @notice Allows a customer to claim the reserved cashback for an unclaimed reward.
    function claimCashback(uint256 rewardId) public {
        // Retrieve and validate the reward
        RewardRequest storage rewardRequest = rewardRequests[rewardId];
        require(rewardRequest.rewardId != 0, "reward does not exist");
        Purchase storage purchase = purchases[rewardRequest.purchaseId];
        require(!rewardRequest.claimed, "reward already claimed");
        // Verify the caller owns the purchase linked to the reward
        require(msg.sender == purchase.customer, "not reward owner");
        // Confirm the contract can pay the cashback
        require(address(this).balance >= rewardRequest.cashbackAmount, "insufficient funds for reward");
        // Mark the reward as claimed and release its reserved funds
        rewardRequest.claimed = true;
        reservedRewardFunds -= rewardRequest.cashbackAmount;
        // Transfer cashback to the customer
        (bool success,) = payable(msg.sender).call{value: rewardRequest.cashbackAmount}("");
        require(success, "cashback transfer failed");
        emit RewardClaimed(msg.sender, rewardId, rewardRequest.cashbackAmount);
    }

    /// @notice Allows the owner to deposit ETH into the contract for reward funding.
    function fundContract() public payable onlyOwner {
        require(msg.value > 0, "funding amount cannot be zero");
        emit ContractFunded(msg.sender, msg.value);
    }

    /// @notice Allows the owner to withdraw ETH that is not reserved for customer rewards.
    function withdrawFunds(uint256 amount) public onlyOwner {
        require(amount > 0, "withdraw amount must be greater than zero");
        // Protect ETH reserved for unclaimed rewards
        require(amount <= address(this).balance - reservedRewardFunds, "withdraw amount exceeds available balance");
        // Transfer the requested amount to the owner
        (bool success,) = payable(msg.sender).call{value: amount}("");
        require(success, "withdrawal failed");
        emit FundsWithdrawn(msg.sender, amount);
    }

    /// @notice Returns all products that are currently available in stock.
    function getAvailableProducts() public view returns (Product[] memory) {
        // Count products that are currently in stock
        uint256 availableCount = 0;
        for (uint256 i = 1; i < nextProductId; i++) {
            Product storage product = products[i];
            if (product.stock > 0) {
                availableCount++;
            }
        }
        // Create a temporary array sized to hold only available products
        Product[] memory availableProducts = new Product[](availableCount);
        // Fill the array with products that currently have stock
        uint256 index = 0;
        for (uint256 i = 1; i < nextProductId; i++) {
            Product storage product = products[i];
            if (product.stock > 0) {
                availableProducts[index] = products[i];
                index++;
            }
        }
        return availableProducts;
    }

    /// @notice Allows the owner to update the cashback minimums and reward percentages.
    function updateRewardRules(
        uint256 newFullPriceMinimum,
        uint256 newDiscountedPriceMinimum,
        uint256 newFullPriceRewardPercentage,
        uint256 newDiscountedPriceRewardPercentage
    ) public onlyOwner {
        // Validate the new minimum purchase amounts
        require(newFullPriceMinimum > 0, "full price minimum cannot be zero");

        require(newDiscountedPriceMinimum > 0, "discounted price minimum cannot be zero");
        // Keep reward percentages within the allowed 1–30% range
        require(
            newFullPriceRewardPercentage > 0 && newFullPriceRewardPercentage <= 30,
            "reward percentage must be between 1 and 30"
        );
        require(
            newDiscountedPriceRewardPercentage > 0 && newDiscountedPriceRewardPercentage <= 30,
            "reward percentage must be between 1 and 30"
        );
        // Requires at least one reward rule to actually change
        require(
            fullPriceMinimum != newFullPriceMinimum || discountedPriceMinimum != newDiscountedPriceMinimum
                || fullPriceRewardPercentage != newFullPriceRewardPercentage
                || discountedPriceRewardPercentage != newDiscountedPriceRewardPercentage,
            "reward rules already set"
        );
        // Apply the new reward policy
        fullPriceMinimum = newFullPriceMinimum;
        discountedPriceMinimum = newDiscountedPriceMinimum;
        fullPriceRewardPercentage = newFullPriceRewardPercentage;
        discountedPriceRewardPercentage = newDiscountedPriceRewardPercentage;
        emit RewardRulesUpdated(
            fullPriceMinimum, discountedPriceMinimum, fullPriceRewardPercentage, discountedPriceRewardPercentage
        );
    }
}
