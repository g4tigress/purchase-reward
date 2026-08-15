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

    uint public fullPriceMinimum = 3000;
    uint public discountedMinimum = 6000;

    uint public fullPriceReward = 10;
    uint public discountedPriceReward = 5;

    uint public nextProductId = 1;
    uint public nextPurchaseId = 1;
    uint public nextRewardId = 1;

    enum ProductList {
        Clothes,
        Shoes,
        Bags,
        Necklace
    }

    struct Product {
        string name;
        uint id;
        uint price;
        uint stock;
        bool isOnDiscount;
        ProductList category;
    }

    struct Purchase {
        uint productId;
        address customer;
        uint quantity;
        uint timeOfPurchase;
        uint totalAmountSpent;
        bool qualifiedForReward;
    }

    struct RewardRequest {
        uint rewardId;
        address customer;
        uint purchaseId;
        uint totalAmountSpent;
        uint cashBackAmount;
        bool approved;
        bool claimed;

    }

    /* addProduct()
    updatePrice()
    updateStock()
    updateName() (optional)
    toggleDiscount() */

    mapping(uint => Product) public products;
    mapping(uint => Purchase) public purchases;
    mapping(address => RewardRequest[]) public rewardRequests;

    /*event successfulPurchase(
        address customer,
        uint producId,
        uint totalAmountSpent,
        uint cashbackEarned
    );*/

    event ProductAdded(string name, uint price, uint productId, bool isOnDiscount);
    event ProductPurchased(string name, uint productId, uint quantity, bool isOnDiscount);
    event ProductPriceUpdated(string name, uint productId, uint oldPrice, uint newPrice);
    event ProductOutOfStock(string name, uint productId);
    event ProductDiscountUpdated(string name, uint productId, bool isOnDiscount);

    constructor() {
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "only the owner can call this function");
        _;
    }

    // adding functions that allow the owner to manage the products. (addProduct, updatePrice, updateStock, updateDiscount)
    function addProduct(
        string memory name,
        uint price,
        uint stock,
        bool isOnDiscount,
        ProductList category
    ) public onlyOwner {
        //only the owner can call these functions
        Product memory newProduct; //create a temporary product
        newProduct.name = name; // copy function parameter into the struct
        newProduct.id = nextProductId; //product id
        newProduct.price = price;
        newProduct.stock = stock;
        newProduct.isOnDiscount = isOnDiscount;
        newProduct.category = category;

        products[nextProductId] = newProduct; //permanently save the product in mapping
        emit ProductAdded(
            newProduct.name,
            newProduct.price,
            newProduct.id,
            newProduct.isOnDiscount
        );

        nextProductId++; //increase the next productid by 1
    }

    function updatePrice(
        uint productId,
        uint newPrice
    ) public onlyOwner {
        Product storage product = products[productId];
        require (product.id != 0, "product does not exist");
        uint oldPrice = product.price;
           product.price = newPrice;

    emit ProductPriceUpdated(
            product.name,
            product.id,
            oldPrice,
            newPrice);
}

    function updateStock (
        uint productId,
        uint newStock
    ) public onlyOwner {
        Product storage product = products[productId];
        require (product.id != 0, "product does not exist");
        product.stock = newStock;
        if (product.stock == 0) {
        emit ProductOutOfStock(
            product.name,
            product.id);
        }
}
    function updateDiscount (
        uint productId,
        bool isOnDiscount
    ) public onlyOwner {
        Product storage product = products[productId];
        require (product.id != 0, "product does not exist");
        product.isOnDiscount = isOnDiscount;
    }

    function buyProduct (
        uint productId,
        uint productQuantity
    ) public {
        Product storage product = products[productId];
        require (product.id != 0, "product does not exist");
        require (productQuantity > 0, "quantity must be greater than zero");
        require (product.stock >= productQuantity, "insufficient stock");
        product.stock -= productQuantity;
        if (product.stock == 0) {
            emit ProductOutOfStock(
                product.name,
                product.id
            );
        }
        Purchase memory newPurchase;
        newPurchase.productId = productId;
        newPurchase.customer = msg.sender;
        newPurchase.quantity = productQuantity;
        newPurchase.timeOfPurchase = block.timestamp;
        newPurchase.totalAmountSpent = product.price * productQuantity;
        newPurchase.qualifiedForReward = false;

        purchases[nextPurchaseId] = newPurchase;
        emit ProductPurchased(
            product.name,
            product.id,
            productQuantity,
            product.isOnDiscount
        );
        nextPurchaseId ++;
    }
        /*if (product.stock < productQuantity) {
            revert InsufficientStock(product.stock);
            }*/
    }
