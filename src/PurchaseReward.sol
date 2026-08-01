//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract MyContract {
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
        uint256 timeOfPurchase;
        uint256 totalAmountSpent;
        bool qualifiedForReward;
    }

    struct RewardRequest {
        address customer;
        uint256 productId;
        uint256 quantity;
        uint256 totalAmountSpent;
    }

    /* addProduct()
    updatePrice()
    updateStock()
    updateName() (optional)
    toggleDiscount() */

    mapping(uint256 => Product) public products;
    mapping(address => RewardRequest) public rewardRequests;

    event successfulPurchase(
        address customer, uint256 idOfItemsBought, uint256 totalAmountSpent, uint256 cashbackEarned
    );

    constructor() {
        owner == msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function addProduct(string memory name, uint256 price, uint256 stock, bool isOnDiscount, ProductList category)
        public
        onlyOwner
    {
        //only the owner can call this functions
        Product memory newProduct; //create a temporary product
        newProduct.name = name; // copy function parameter into the struct
        newProduct.id = nextProductId; //product id
        newProduct.price = price;
        newProduct.stock = stock;
        newProduct.isOnDiscount = isOnDiscount;
        newProduct.category = category;

        products[nextProductId] = newProduct; //permanently save the product in mapping
        nextProductId++; //increase the next productid by 1
    }

    function updatePrice(uint256 productId, uint256 newPrice) public onlyOwner {}
}
