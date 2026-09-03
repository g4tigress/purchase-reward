// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {PurchaseReward} from "../src/PurchaseReward.sol";

contract PurchaseRewardTest is Test {
    PurchaseReward purchaseReward;

    function setUp() public {
        purchaseReward = new PurchaseReward();
    }

    function testInitialNextProductId() public view {
        assertEq(purchaseReward.nextProductId(), 1);
    }

    function testInitialNextPurchaseId() public view {
        assertEq(purchaseReward.nextPurchaseId(), 1);
    }

    function testInitialNextRewardId() public view {
        assertEq(purchaseReward.nextRewardId(), 1);
    }

    function testInitialReservedRewardFunds() public view {
        assertEq(purchaseReward.reservedRewardFunds(), 0);
    }

    function testOwnerIsDeployer() public view {
        assertEq(purchaseReward.owner(), address(this));
    }

    function testAddProductIncrementsNextProductId() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        assertEq(purchaseReward.nextProductId(), 2);
    }
    function testAddProductStoresCorrectProductData() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
    (
        string memory name,
        uint256 id,
        uint256 price,
        uint256 stock,
        bool isOnDiscount,
        PurchaseReward.ProductList category
    ) = purchaseReward.products(1);

    assertEq(id, 1);
    assertEq(stock, 10);
    assertEq(price, 0.03 ether);
    assertEq(isOnDiscount, false);
    assertEq(name, "Bag");
    assertEq(uint256 (category), uint256 (PurchaseReward.ProductList.Bags));
    }

}
