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

    function testAddProduct() public {
        purchaseReward.addProduct(
            "Rice",
            5000,
            20,
            false,
            PurchaseReward.ProductList.Bags
        );
    }
}
