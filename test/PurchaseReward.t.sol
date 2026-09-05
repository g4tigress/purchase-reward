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
        assertEq(uint256(category), uint256(PurchaseReward.ProductList.Bags));
    }

    function testAddProductRevertsWhenPriceIsZero() public {
        vm.expectRevert("product price cannot be set to zero");
        purchaseReward.addProduct("Bag", 0, 10, false, PurchaseReward.ProductList.Bags);
    }

    function testAddProductRevertsWhenStockIsZero() public {
        vm.expectRevert("stock amount cannot be zero");
        purchaseReward.addProduct("Bag", 0.03 ether, 0, false, PurchaseReward.ProductList.Bags);
    }

    function testAddProductRevertsWhenNameIsEmpty() public {
        vm.expectRevert("product name cannot be empty");
        purchaseReward.addProduct("", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
    }

    function testAddProductRevertsWhenCallerIsNotOwner() public {
        address nonOwner = address(0x123);

        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);

        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
    }

    function testUpdatePriceChangesProductPrice() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        purchaseReward.updatePrice(1, 0.05 ether);
        (,, uint256 price,,,) = purchaseReward.products(1);

        assertEq(price, 0.05 ether);
    }

    function testUpdatePriceRevertsWhenNewPriceIsZero() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        vm.expectRevert("new price cannot be zero");
        purchaseReward.updatePrice(1, 0);
    }

    function testUpdatePriceRevertsWhenPriceIsAlreadySet() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        vm.expectRevert("price already set");
        purchaseReward.updatePrice(1, 0.03 ether);
    }

    function testUpdatePriceRevertsWhenProductDoesNotExist() public {
        vm.expectRevert("product does not exist");
        purchaseReward.updatePrice(1, 0.05 ether);
    }

    function testUpdatePriceRevertsWhenCallerIsNotOwner() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address nonOwner = address(0x123);

        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);

        purchaseReward.updatePrice(1, 0.05 ether);
    }

    function testRestockProductIncreasesStock() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        purchaseReward.restockProduct(1, 5);
        (,,, uint256 stock,,) = purchaseReward.products(1);
        assertEq(stock, 15);
    }

    function testRestockProductRevertsWhenStockToAddIsZero() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        vm.expectRevert("stock amount cannot be zero");
        purchaseReward.restockProduct(1, 0);
    }

    function testRestockProductRevertsWhenProductDoesNotExist() public {
        vm.expectRevert("product does not exist");
        purchaseReward.restockProduct(1, 5);
    }

    function testRestockProductRevertsWhenCallerIsNotOwner() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address nonOwner = address(0x123);
        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);
        purchaseReward.restockProduct(1, 5);
    }

    function testUpdatesDiscountStatus() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        purchaseReward.updateDiscount(1, true);

        (,,,, bool isOnDiscount,) = purchaseReward.products(1);

        assertTrue(isOnDiscount);
    }

    function testUpdateDiscountRevertsWhenStatusIsAlreadySet() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        vm.expectRevert("discount status already set");
        purchaseReward.updateDiscount(1, false);
    }

    function testUpdateDiscountRevertsWhenProductDoesNotExist() public {
        vm.expectRevert("product does not exist");
        purchaseReward.updateDiscount(1, true);
    }

    function testUpdateDiscountRevertsWhenCallerIsNotOwner() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address nonOwner = address(0x123);

        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);

        purchaseReward.updateDiscount(1, true);
    }
}
