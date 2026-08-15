//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract PurchaseReward {
    /*
    Contract name
    State variable
    Enum
    Struct
    Mapping
    Event
    Constructor
    Modifier
    Functions
    Emit
    */

    address private owner;
    /*uint public rewardPerPurchase = 10;*/

    uint256 public fullPriceMinimum = 3000;
    uint256 public discountedMinimum = 6000;

    uint256 public fullPriceReward = 10;
    uint256 public discountedPriceReward = 5;

    uint256 public nextProductId = 1;
    uint256 public nextPurchaseId = 1;
    uint256 public nextRewardId = 1;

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
        uint256 timeOfPurchase;
        uint256 totalAmountSpent;
        bool qualifiedForReward;
    }

    struct RewardRequest {
        uint256 rewardId;
        address customer;
        uint256 purchaseId;
        uint256 totalAmountSpent;
        uint256 cashBackAmount;
        bool approved;
        bool claimed;
    }

    /* addProduct()
    updatePrice()
    updateStock()
    updateName() (optional)
    toggleDiscount() */

    mapping(uint256 => Product) public products;
    mapping(uint256 => Purchase) public purchases;
    mapping(address => RewardRequest[]) public rewardRequests;

    /*event successfulPurchase(
        address customer,
        uint producId,
        uint totalAmountSpent,
        uint cashbackEarned
    );*/

    event ProductAdded(string name, uint256 price, uint256 productId, bool isOnDiscount);
    event ProductPurchased(string name, uint256 productId, uint256 quantity, bool isOnDiscount);
    event ProductPriceUpdated(string name, uint256 productId, uint256 oldPrice, uint256 newPrice);
    event ProductOutOfStock(string name, uint256 productId);
    event ProductDiscountUpdated(string name, uint256 productId, bool isOnDiscount);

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
    }

    function buyProduct(uint256 productId, uint256 productQuantity) public {
        Product storage product = products[productId];
        require(product.id != 0, "product does not exist");
        require(productQuantity > 0, "quantity must be greater than zero");
        require(product.stock >= productQuantity, "insufficient stock");
        product.stock -= productQuantity;
        if (product.stock == 0) {
            emit ProductOutOfStock(product.name, product.id);
        }
        Purchase memory newPurchase;
        newPurchase.productId = productId;
        newPurchase.customer = msg.sender;
        newPurchase.quantity = productQuantity;
        newPurchase.timeOfPurchase = block.timestamp;
        newPurchase.totalAmountSpent = product.price * productQuantity;
        newPurchase.qualifiedForReward = false;

        purchases[nextPurchaseId] = newPurchase;
        emit ProductPurchased(product.name, product.id, productQuantity, product.isOnDiscount);
        nextPurchaseId++;
    }
    /*if (product.stock < productQuantity) {
        revert InsufficientStock(product.stock);
        }*/
}
