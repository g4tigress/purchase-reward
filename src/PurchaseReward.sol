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
        bool wasOnDiscount;
    }

    struct RewardRequest {
        uint256 rewardId;
        uint256 purchaseId;
        uint256 cashBackAmount;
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

    constructor() {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "only the owner can call this function");
        _;
    }

    // adding functions that allow the owner to manage the products. (addProduct, updatePrice, updateStock, updateDiscount)
    function addProduct(string memory name, uint256 price, uint256 stock, bool isOnDiscount, ProductList category)
        public
        onlyOwner
    {
        //only the owner can call these functions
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

    function updatePrice(uint256 productId, uint256 newPrice) public onlyOwner {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        uint256 oldPrice = product.price;
        product.price = newPrice;

        emit ProductPriceUpdated(product.name, product.id, oldPrice, newPrice);
    }

    function updateStock(uint256 productId, uint256 newStock) public onlyOwner {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        product.stock = newStock;
        if (product.stock == 0) {
            emit ProductOutOfStock(product.name, product.id);
        }
    }

    function updateDiscount(uint256 productId, bool isOnDiscount) public onlyOwner {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        product.isOnDiscount = isOnDiscount;
        emit ProductDiscountUpdated(product.name, product.id, product.isOnDiscount);
    }

    function buyProduct(uint256 productId, uint256 productQuantity) public payable {
        Product storage product = products[productId];

        // Validate product and purchase
        require(product.id != 0, "product does not exist");
        require(productQuantity > 0, "quantity must be greater than zero");
        require(product.stock >= productQuantity, "insufficient stock");
        require(msg.value == product.price * productQuantity, "incorrect amount");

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

        // Calculate amount spent
        newPurchase.totalAmountSpent = msg.value;

        // Save purchase
        purchases[nextPurchaseId] = newPurchase;

        // Emit purchase event
        emit ProductPurchased(product.name, product.id, productQuantity, product.isOnDiscount);

        // Increment ID
        nextPurchaseId++;
    }

    function requestCashback(uint256 purchaseId) public {
        Purchase storage purchase = purchases[purchaseId];
        require(purchase.purchaseId != 0, "purchase does not exist");
        require(msg.sender == purchase.customer, "not purchase owner");
        require(!cashbackRequested[purchaseId], "request already exists");
        uint256 rewardPercentage;
        if (purchase.wasOnDiscount) {
            require(purchase.totalAmountSpent >= discountedPriceMinimum, "not qualified for reward");
            rewardPercentage = discountedPriceRewardPercentage;
        } else {
            require(purchase.totalAmountSpent >= fullPriceMinimum, "not qualified for reward");
            rewardPercentage = fullPriceRewardPercentage;
        }
        uint256 cashBackAmount = purchase.totalAmountSpent * rewardPercentage / 100;
        require(address(this).balance - reservedRewardFunds >= cashBackAmount, "insufficient funds to reserve reward");
        RewardRequest memory newRewardRequest;
        newRewardRequest.rewardId = nextRewardId;
        newRewardRequest.purchaseId = purchaseId;
        newRewardRequest.cashBackAmount = cashBackAmount;
        newRewardRequest.claimed = false;
        rewardRequests[nextRewardId] = newRewardRequest;
        reservedRewardFunds += cashBackAmount;
        cashbackRequested[purchaseId] = true;
        emit RewardRequested(msg.sender, purchaseId, cashBackAmount);
        nextRewardId++;
    }

    function claimCashback(uint256 rewardId) public {
        RewardRequest storage rewardRequest = rewardRequests[rewardId];
        require(rewardRequest.rewardId != 0, "Reward request does not exist");
        Purchase storage purchase = purchases[rewardRequest.purchaseId];
        require(!rewardRequest.claimed, "reward already claimed");
        require(msg.sender == purchase.customer, "not reward owner");
        require(address(this).balance >= rewardRequest.cashBackAmount, "insufficient funds for reward");
        rewardRequest.claimed = true;
        reservedRewardFunds -= rewardRequest.cashBackAmount;
        (bool success,) = payable(msg.sender).call{value: rewardRequest.cashBackAmount}("");
        require(success, "cashback transfer failed");
    }

    function fundContract() public payable onlyOwner {
        require(msg.value > 0, "can't send zero eth");
    }

    function withdrawFunds(uint256 amount) public onlyOwner {
        require(amount > 0, "withdraw amount must be greater than zero");
        require(amount <= address(this).balance - reservedRewardFunds, "withdraw request exceeds available balance");
        (bool success,) = payable(msg.sender).call{value: amount}("");
        require(success, "withdrawal failed");
    }

    /*if (product.stock < productQuantity) {
        revert InsufficientStock(product.stock);
        }*/
}
