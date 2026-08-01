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

    uint public fullPriceMinimum = 3000;
    uint public discountedMinimum = 6000;

    uint public fullPriceReward = 10;
    uint public discountedPriceReward = 5;

    uint public nextProductId = 1;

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
        uint timeOfPurchase;
        uint totalAmountSpent;
        bool qualifiedForReward;
    }

    struct RewardRequest {
        address customer;
        uint productId;
        uint quantity;
        uint totalAmountSpent;
    }

    /* addProduct()
updatePrice()
updateStock()
updateName() (optional)
toggleDiscount() */

    mapping(uint => Product) public products;
    mapping(address => RewardRequest) public rewardRequests;

    event successfulPurchase(
        address customer,
        uint idOfItemsBought,
        uint totalAmountSpent,
        uint cashbackEarned
    );

    constructor() {
        owner == msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    function addProduct(
        string memory name,
        uint price,
        uint stock,
        bool isOnDiscount,
        ProductList category
    ) public onlyOwner {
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

    function updatePrice(uint productId, uint newPrice) public onlyOwner {}
}
