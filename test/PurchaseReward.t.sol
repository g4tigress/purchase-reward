// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {PurchaseReward} from "../src/PurchaseReward.sol";

contract PurchaseRewardTest is Test {
    PurchaseReward purchaseReward;

    event ProductOutOfStock(string name, uint256 productId);
    receive() external payable {}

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

    function testBuyProductReducesStock() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.06 ether}(1, 2);

        (,,, uint256 stock,,) = purchaseReward.products(1);

        assertEq(stock, 8);
    }

    function testBuyProductIncrementsNextPurchaseId() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address customer = address(0x456);
        vm.deal(customer, 1 ether);
        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.06 ether}(1, 2);
        assertEq(purchaseReward.nextPurchaseId(), 2);
    }

    function testPurchaseWasStoredSuccessfully() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.06 ether}(1, 2);
        (
            uint256 productId,
            address storedCustomer,
            uint256 quantity,
            uint256 purchaseId,
            uint256 timeOfPurchase,
            uint256 totalAmountSpent,
            bool wasOnDiscount
        ) = purchaseReward.purchases(1);

        assertEq(productId, 1);
        assertEq(storedCustomer, customer);
        assertEq(quantity, 2);
        assertEq(purchaseId, 1);
        assertEq(timeOfPurchase, block.timestamp);
        assertEq(totalAmountSpent, 0.06 ether);
        assertFalse(wasOnDiscount);
    }

    function testBuyProductIncreasesContractBalance() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.06 ether}(1, 2);

        assertEq(address(purchaseReward).balance, 0.06 ether);
    }

    function testBuyProductRevertsWhenPaymentIsIncorrect() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        vm.expectRevert("incorrect payment amount");

        purchaseReward.buyProduct{value: 0.05 ether}(1, 2);
    }

    function testBuyProductRevertsWhenQuantityIsZero() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.expectRevert("quantity must be greater than zero");
        vm.prank(customer);

        purchaseReward.buyProduct{value: 0}(1, 0);
    }

    function testBuyProductRevertsWhenStockIsInsufficient() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address customer = address(0x456);
        vm.deal(customer, 1 ether);
        vm.expectRevert("insufficient stock");
        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.33 ether}(1, 11);
    }

    function testBuyProductRevertsWhenProductDoesNotExist() public {
        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.expectRevert("product does not exist");
        vm.prank(customer);

        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);
    }

    function testEventEmitsWhenProductIsOutOfStock() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 2, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.expectEmit();
        emit ProductOutOfStock("Bag", 1);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.06 ether}(1, 2);

        (,,, uint256 stock,,) = purchaseReward.products(1);

        assertEq(stock, 0);
    }

    function testRequestCashbackCreatesReward() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);

        vm.prank(customer);
        purchaseReward.requestCashback(1);

        (uint256 rewardId, uint256 purchaseId, uint256 cashbackAmount, bool claimed) = purchaseReward.rewardRequests(1);

        assertEq(rewardId, 1);
        assertEq(purchaseId, 1);
        assertEq(cashbackAmount, 0.003 ether);
        assertFalse(claimed);

        assertEq(purchaseReward.reservedRewardFunds(), 0.003 ether);
        assertTrue(purchaseReward.cashbackRequested(1));
        assertEq(purchaseReward.nextRewardId(), 2);
    }

    function testRequestCashbackRevertsWhenAlreadyRequested() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);

        vm.prank(customer);
        purchaseReward.requestCashback(1);

        vm.expectRevert("cashback already requested");
        vm.prank(customer);
        purchaseReward.requestCashback(1);
    }

    function testRequestCashbackRevertsWhenPurchaseIsNotEligible() public {
        purchaseReward.addProduct("Bag", 0.01 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.01 ether}(1, 1);

        vm.expectRevert("not eligible for cashback");
        vm.prank(customer);
        purchaseReward.requestCashback(1);
    }

    function testRequestCashbackUsesDiscountedRewardPercentage() public {
        purchaseReward.addProduct("Bag", 0.06 ether, 10, true, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.06 ether}(1, 1);

        vm.prank(customer);
        purchaseReward.requestCashback(1);

        (,, uint256 cashbackAmount,) = purchaseReward.rewardRequests(1);

        assertEq(cashbackAmount, 0.003 ether);
    }

    function testRequestCashbackRevertsWhenDiscountedPurchaseIsNotEligible() public {
        purchaseReward.addProduct("Bag", 0.04 ether, 10, true, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.04 ether}(1, 1);

        vm.expectRevert("not eligible for cashback");
        vm.prank(customer);

        purchaseReward.requestCashback(1);
    }

    function testRequestCashbackRevertsWhenPurchaseDoesNotExist() public {
        vm.expectRevert("purchase does not exist");
        purchaseReward.requestCashback(1);
    }

    function testRequestCashbackRevertsWhenFundsCannotBeReserved() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);

        vm.deal(address(purchaseReward), 0);

        vm.expectRevert("insufficient funds to reserve reward");
        vm.prank(customer);
        purchaseReward.requestCashback(1);
    }

    function testClaimCashbackTransfersReward() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);
        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);
        vm.prank(customer);
        purchaseReward.requestCashback(1);
        uint256 customerBalanceBefore = customer.balance;
        vm.prank(customer);
        purchaseReward.claimCashback(1);
        uint256 customerBalanceAfter = customer.balance;
        (,,, bool claimed) = purchaseReward.rewardRequests(1);
        assertEq(customerBalanceAfter, customerBalanceBefore + 0.003 ether);
        assertTrue(claimed);
        assertEq(purchaseReward.reservedRewardFunds(), 0);
    }

    function testClaimCashbackRevertsWhenRewardAlreadyClaimed() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address customer = address(0x456);
        vm.deal(customer, 1 ether);
        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);
        vm.prank(customer);
        purchaseReward.requestCashback(1);
        vm.prank(customer);
        purchaseReward.claimCashback(1);
        vm.expectRevert("reward already claimed");
        vm.prank(customer);
        purchaseReward.claimCashback(1);
    }

    function testClaimCashbackRevertsWhenCallerIsNotRewardOwner() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);

        vm.prank(customer);
        purchaseReward.requestCashback(1);

        address nonOwner = address(0x123);

        vm.expectRevert("not reward owner");
        vm.prank(nonOwner);

        purchaseReward.claimCashback(1);
    }

    function testClaimCashbackRevertsWhenRewardDoesNotExist() public {
        vm.expectRevert("reward does not exist");
        purchaseReward.claimCashback(1);
    }

    function testClaimCashbackRevertsWhenContractHasInsufficientFunds() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address customer = address(0x456);
        vm.deal(customer, 1 ether);
        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);
        vm.prank(customer);
        purchaseReward.requestCashback(1);
        vm.deal(address(purchaseReward), 0);
        vm.expectRevert("insufficient funds for reward");
        vm.prank(customer);
        purchaseReward.claimCashback(1);
    }

    function testFundContractIncreasesContractBalance() public {
        vm.deal(address(this), 1 ether);

        purchaseReward.fundContract{value: 1 ether}();

        assertEq(address(purchaseReward).balance, 1 ether);
    }

    function testFundContractRevertsWhenFundingAmountIsZero() public {
        vm.expectRevert("funding amount cannot be zero");
        purchaseReward.fundContract{value: 0}();
    }

    function testFundContractRevertsWhenCallerIsNotOwner() public {
        address nonOwner = address(0x345);
        vm.deal(nonOwner, 1 ether);

        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);

        purchaseReward.fundContract{value: 1 ether}();
    }

    function testWithdrawFundsReducesContractBalance() public {
        vm.deal(address(this), 1 ether);
        purchaseReward.fundContract{value: 1 ether}();

        uint256 ownerBalanceBefore = address(this).balance;

        purchaseReward.withdrawFunds(0.4 ether);

        uint256 ownerBalanceAfter = address(this).balance;

        assertEq(address(purchaseReward).balance, 0.6 ether);
        assertEq(ownerBalanceAfter, ownerBalanceBefore + 0.4 ether);
    }

    function testWithdrawFundsRevertsWhenAmountIsZero() public {
        vm.expectRevert("withdraw amount must be greater than zero");
        purchaseReward.withdrawFunds(0);
    }

    function testWithdrawFundsRevertsWhenAmountExceedsBalance() public {
        vm.deal(address(this), 1 ether);
        purchaseReward.fundContract{value: 1 ether}();

        vm.expectRevert("withdraw amount exceeds available balance");
        purchaseReward.withdrawFunds(1.5 ether);
    }

    function testWithdrawFundsRevertsWhenFundsAreReserved() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        address customer = address(0x456);
        vm.deal(customer, 1 ether);
        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.03 ether}(1, 1);
        vm.prank(customer);
        purchaseReward.requestCashback(1);
        vm.deal(address(this), 0.97 ether);
        purchaseReward.fundContract{value: 0.97 ether}();
        vm.expectRevert("withdraw amount exceeds available balance");
        purchaseReward.withdrawFunds(1 ether);
    }

    function testWithdrawalRevertsWhenNotOwner() public {
        vm.deal(address(this), 1 ether);
        purchaseReward.fundContract{value: 1 ether}();

        address nonOwner = address(0x123);

        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);

        purchaseReward.withdrawFunds(0.5 ether);
    }

    function testGetAvailableProductsReturnsEmptyArrayWhenNoProductsExist() public view {
        PurchaseReward.Product[] memory availableProducts = purchaseReward.getAvailableProducts();

        assertEq(availableProducts.length, 0);
    }

    function testGetAvailableProductsReturnsAllProductsInStock() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);
        purchaseReward.addProduct("Shoes", 0.06 ether, 5, true, PurchaseReward.ProductList.Shoes);
        purchaseReward.addProduct("Necklace", 0.04 ether, 9, false, PurchaseReward.ProductList.Necklace);
        PurchaseReward.Product[] memory availableProducts = purchaseReward.getAvailableProducts();
        assertEq(availableProducts.length, 3);
    }

    function testGetAvailableProductsExcludesSoldOutProducts() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        purchaseReward.addProduct("Shoes", 0.06 ether, 5, true, PurchaseReward.ProductList.Shoes);

        purchaseReward.addProduct("Necklace", 0.04 ether, 9, false, PurchaseReward.ProductList.Necklace);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.3 ether}(2, 5);

        PurchaseReward.Product[] memory availableProducts = purchaseReward.getAvailableProducts();

        assertEq(availableProducts.length, 2);
        assertEq(availableProducts[0].name, "Bag");
        assertEq(availableProducts[1].name, "Necklace");
    }

    function testGetAvailableProductsIncludesRestockedProduct() public {
        purchaseReward.addProduct("Bag", 0.03 ether, 10, false, PurchaseReward.ProductList.Bags);

        purchaseReward.addProduct("Shoes", 0.06 ether, 5, true, PurchaseReward.ProductList.Shoes);

        purchaseReward.addProduct("Necklace", 0.04 ether, 9, false, PurchaseReward.ProductList.Necklace);

        address customer = address(0x456);
        vm.deal(customer, 1 ether);

        vm.prank(customer);
        purchaseReward.buyProduct{value: 0.3 ether}(2, 5);

        PurchaseReward.Product[] memory beforeRestock = purchaseReward.getAvailableProducts();

        assertEq(beforeRestock.length, 2);

        purchaseReward.restockProduct(2, 3);

        PurchaseReward.Product[] memory afterRestock = purchaseReward.getAvailableProducts();

        assertEq(afterRestock.length, 3);
        assertEq(afterRestock[1].name, "Shoes");
    }

    function testUpdateRewardRulesUpdatesAllRules() public {
        purchaseReward.updateRewardRules(0.03 ether, 0.06 ether, 15, 8);

        assertEq(purchaseReward.fullPriceMinimum(), 0.03 ether);
        assertEq(purchaseReward.discountedPriceMinimum(), 0.06 ether);
        assertEq(purchaseReward.fullPriceRewardPercentage(), 15);
        assertEq(purchaseReward.discountedPriceRewardPercentage(), 8);
    }

    function testUpdateRewardRulesRevertsWhenFullPriceMinimumIsZero() public {
        vm.expectRevert("full price minimum cannot be zero");

        purchaseReward.updateRewardRules(0, 0.06 ether, 15, 8);
    }

    function testUpdateRewardRulesRevertsWhenDiscountedPriceMinimumIsZero() public {
        vm.expectRevert("discounted price minimum cannot be zero");
        purchaseReward.updateRewardRules(0.03 ether, 0, 15, 8);
    }

    function testUpdateRewardRulesRevertsWhenFullPriceRewardPercentageIsZero() public {
        vm.expectRevert("reward percentage must be between 1 and 30");

        purchaseReward.updateRewardRules(0.03 ether, 0.06 ether, 0, 8);
    }

    function testUpdateRewardRulesRevertsWhenFullPriceRewardPercentageExceedsThirty() public {
        vm.expectRevert("reward percentage must be between 1 and 30");

        purchaseReward.updateRewardRules(0.03 ether, 0.06 ether, 31, 8);
    }

    function testUpdateRewardRulesRevertsWhenDiscountedRewardPercentageIsZero() public {
        vm.expectRevert("reward percentage must be between 1 and 30");

        purchaseReward.updateRewardRules(0.03 ether, 0.06 ether, 15, 0);
    }

    function testUpdateRewardRulesRevertsWhenDiscountedRewardPercentageExceedsThirty() public {
        vm.expectRevert("reward percentage must be between 1 and 30");

        purchaseReward.updateRewardRules(0.03 ether, 0.06 ether, 15, 31);
    }

    function testUpdateRewardRulesRevertsWhenRulesAreAlreadySet() public {
        vm.expectRevert("reward rules already set");

        purchaseReward.updateRewardRules(0.02 ether, 0.05 ether, 10, 5);
    }

    function testUpdateRewardRulesAllowsSingleRuleChange() public {
        purchaseReward.updateRewardRules(0.02 ether, 0.05 ether, 15, 5);

        assertEq(purchaseReward.fullPriceRewardPercentage(), 15);
    }

    function testUpdateRewardRulesRevertsWhenCallerIsNotOwner() public {
        address nonOwner = address(0x123);

        vm.expectRevert("only the owner can call this function");
        vm.prank(nonOwner);

        purchaseReward.updateRewardRules(0.03 ether, 0.06 ether, 15, 8);
    }
}
