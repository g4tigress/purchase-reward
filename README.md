# Purchase Reward

## Overview

PurchaseReward is a Solidity smart contract that allows customers to purchase products and earn cashback rewards for their patronage. Customers can browse available products, view details such as price, stock, and discount status, and make purchases directly with ETH.

Both full-price and discounted purchases can qualify for cashback once they meet their respective minimum purchase requirements. Eligible customers can request and claim their cashback rewards through the contract.

The reward system is designed as a sales incentive: it rewards customer patronage while encouraging customers to make qualifying purchases to earn cashback.

## How It Works

1. The owner adds products with their name, price, stock quantity, product category (such as clothes, shoes, bags, or necklaces), and discount status.

2. Customers can view products that are currently available in stock, along with details such as their price, remaining stock, category, and discount status.

3. A customer purchases a product by selecting its product ID and quantity and paying the exact required amount in ETH.

4. After a successful purchase, the contract reduces the product's stock and stores a purchase record containing details about the transaction.

5. The contract determines cashback eligibility using separate reward rules for full-price and discounted purchases.

6. If a purchase qualifies, the customer can request cashback. The contract calculates the cashback using the applicable reward percentage and reserves the required ETH for that reward.

7. The customer can claim the cashback, which transfers the reserved reward to their wallet.

8. Reward rules, including minimum qualifying purchase amounts and cashback percentages, can be updated by the contract owner.

## Reward System

PurchaseReward allows both full-price and discounted purchases to earn cashback, but each follows a different reward rule.

### Current Reward Rules

| Purchase Type | Minimum Purchase | Cashback |
| --- | ---: | ---: |
| Full-price | 0.02 ETH | 10% |
| Discounted | 0.05 ETH | 5% |

Customers buying at full price receive a higher cashback percentage and qualify at a lower minimum because they do not already benefit from a product discount.

Customers buying discounted products already receive an upfront price reduction, so they must meet a higher purchase minimum before qualifying for an additional cashback reward, which is also calculated at a lower percentage.

The contract owner can update both minimum purchase amounts and cashback percentages. Reward percentages must remain between **1% and 30%**.

### Dynamic Reward Rules

Reward eligibility is evaluated when cashback is requested, not when the original purchase is made.

This gives customers a choice: they may request cashback under the current rules or wait in the hope that future rules become more favorable. Waiting also carries the risk that the rules become less favorable.

The product's discount status is different. It is recorded at the time of purchase and does not change afterward. A purchase made while a product was discounted will therefore always be treated as a discounted purchase, even if the product's discount status later changes.

Once cashback is requested, the calculated amount is stored and reserved for the customer. Later reward-rule updates do not change that amount.

In short:

- **Before the request:** current reward minimums and percentages apply.
- **After the request:** the cashback amount is fixed and reserved.
- **After the claim:** the reserved cashback is transferred to the customer and the reward is marked as claimed.

## Product Management

Product administration is restricted to the contract owner. Only the owner can add new products, update product prices, restock inventory, or change a product's discount status.

These operations are treated as administrative responsibilities because they directly affect the store's inventory, pricing, and sales strategy. Customers can interact with the store and make purchases, but they cannot decide when prices, stock levels, or discount conditions are changed.

Each product stores:

- a product name;
- a unique product ID;
- a price in ETH;
- the available stock quantity;
- whether the product is currently discounted; and
- a product category, such as clothes, shoes, bags, or necklaces.

### Available Products

Customers can call `getAvailableProducts()` to retrieve products that currently have stock available for purchase.

Products whose stock has reached zero are excluded from the returned array. This keeps the result focused on products a customer can actually purchase rather than unavailable inventory.

If a sold-out product is later restocked by the owner, it automatically becomes visible through `getAvailableProducts()` again.

## Purchase System

Customers purchase products by providing a product ID, selecting a quantity, and sending the exact required amount in ETH.

The required payment is calculated as:

`product price × quantity`

The contract requires the customer to send the exact amount rather than allowing overpayment and refunding the difference. This keeps the payment flow simpler and avoids introducing unnecessary refund logic and additional transfer failure cases.

After a successful purchase, the contract reduces the product's available stock and creates a purchase record containing:

- the product ID;
- the customer's address;
- the quantity purchased;
- a unique purchase ID;
- the purchase timestamp;
- the total amount spent; and
- whether the product was discounted at the time of purchase.

The discount status is recorded when the purchase occurs rather than being checked later from the current product state. This preserves an accurate historical record even if the owner changes the product's discount status afterward.

These purchase records provide a reference for future cashback requests and make it possible to verify the circumstances under which a purchase was originally made.

## Cashback Lifecycle

Cashback is handled as a separate process from the original purchase rather than being paid automatically during checkout.

This keeps customers actively involved in the reward experience. After making an eligible purchase, the customer chooses when to request their cashback and later claims the reward themselves, making the reward a visible part of their interaction with the store rather than an automatic background process.

The cashback lifecycle follows these stages:

1. **Purchase:** The customer makes a purchase, and the contract records the purchase details and discount status at the time of purchase.

2. **Eligibility:** When cashback is requested, the contract checks the purchase against the current reward rules for either a full-price or discounted purchase.

3. **Request:** If the purchase qualifies, the contract calculates the cashback amount and creates a reward request. Only one cashback request can be created for each purchase.

4. **Reservation:** The calculated cashback amount is added to `reservedRewardFunds`. This marks that amount of ETH as committed to an existing customer reward.

5. **Claim:** The customer who made the purchase can claim the reward. The contract marks the reward as claimed, releases its reserved amount, and transfers the cashback to the customer's wallet.

Separating the request and claim stages also allows the contract to confirm that sufficient funds are available and reserve the customer's cashback before the eventual payout.

## Contract Funding and Withdrawals

PurchaseReward holds ETH to support customer purchases and cashback rewards.

The contract owner can add ETH through `fundContract()` to provide additional liquidity for cashback payments. ETH received from product purchases also remains in the contract and contributes to its overall balance.

### Reserved Reward Funds

When an eligible customer requests cashback, the contract calculates the reward amount and adds it to `reservedRewardFunds`.

The reserved ETH remains in the contract's balance, but it is treated as funds already committed to an existing customer reward. Consequently, it cannot be withdrawn by the contract owner while the reward remains unclaimed.

This mechanism protects customers from a situation where a cashback request has been successfully created, but the funds needed to pay that reward are subsequently withdrawn by the owner.

### Owner Withdrawals

The contract owner can withdraw only the ETH that is not reserved for outstanding customer rewards.

The amount available for withdrawal is calculated as:

`available funds = contract balance - reservedRewardFunds`

If a withdrawal exceeds the available amount, the transaction reverts, protecting funds committed to existing cashback rewards.

When a customer successfully claims a reward, the corresponding amount is deducted from `reservedRewardFunds` and transferred to the customer's wallet. This releases the reservation because the reward has now been paid.

## Access Control

PurchaseReward separates administrative operations from customer-facing operations.

Administrative functions are restricted to the contract owner because customers should not be able to control operations that affect the store's inventory, pricing, reward policy, or funds.

### Owner-Only Operations

Only the contract owner can:

- add new products;
- update product prices;
- restock products;
- change product discount status;
- fund the contract;
- withdraw available funds; and
- update the cashback reward rules.

### Customer Operations

Customers can:

- view products currently available for purchase;
- purchase products by paying the required amount in ETH;
- request cashback for purchases they own; and
- claim cashback rewards belonging to them.

Ownership is also enforced at the individual purchase and reward level. A customer cannot request cashback for another customer's purchase or claim a reward belonging to another customer.

## Contract Architecture

PurchaseReward is built around three main records: `Product`, `Purchase`, and `RewardRequest`. Each record has its own unique ID and is linked to related records through those IDs.

### Product

A product stores:

- the product name;
- a unique product ID;
- the price in ETH;
- the available stock quantity;
- whether the product is currently discounted; and
- the product category.

### Purchase

A purchase stores:

- the `productId` of the product purchased;
- the customer's address;
- the quantity purchased;
- a unique `purchaseId`;
- the purchase timestamp;
- the total amount spent; and
- whether the product was discounted at the time of purchase.

Historical details such as `totalAmountSpent` and `wasOnDiscount` are stored directly in the purchase record because a product's price or discount status may change later. This preserves the conditions under which the original purchase was made.

### RewardRequest

A reward request stores:

- a unique `rewardId`;
- the `purchaseId` that qualified for the reward;
- the calculated cashback amount; and
- whether the reward has been claimed.

### Record Relationships

Products, purchases, and rewards use separate incrementing IDs because they represent different types of records.

A customer can make multiple purchases, and each purchase may refer to a different product. A reward must also be connected to the specific purchase that qualified for it.

The relationship can be represented as:

`Product → Purchase → RewardRequest`

For example:

`Product #3 → Purchase #5 → Reward #2`

In this example, Purchase #5 records a purchase of Product #3, while Reward #2 was created from Purchase #5.

Linking records through IDs keeps each struct focused on its own data and avoids unnecessarily copying entire product or purchase records into other structs.

## Built With

- **Solidity** — smart contract development
- **Foundry** — building, formatting, and testing
- **Forge Standard Library (`forge-std`)** — testing utilities and Foundry cheatcodes

## Testing

PurchaseReward is tested with Foundry. The tests check both that the main features work as expected and that invalid actions are rejected correctly.

The test suite covers the full contract flow, from adding products and making purchases to requesting cashback, claiming rewards, and managing the contract's funds.

### What Is Tested

The tests cover:

- creating products and validating their details;
- updating prices, stock, and discount status;
- purchasing products with the correct amount of ETH;
- reducing stock and detecting when a product sells out;
- storing purchase records correctly;
- calculating cashback for both full-price and discounted purchases;
- checking whether a purchase qualifies for cashback;
- creating, reserving, and claiming cashback rewards;
- preventing duplicate cashback requests and claims;
- preventing customers from accessing purchases or rewards that do not belong to them;
- funding the contract and withdrawing available funds;
- protecting ETH that has already been reserved for customer rewards;
- returning only products that are currently available for purchase;
- making restocked products available again;
- updating and validating reward rules;
- restricting administrative functions to the contract owner; and
- checking that expected events are emitted.

The tests also cover common failure cases such as zero values, incorrect payments, insufficient stock, nonexistent records, unauthorized callers, and insufficient contract funds.

### Running the Tests

Run the complete test suite with:

```bash
forge test
```

Before committing changes, I use:

```bash
forge fmt && forge build && forge test
```

This checks formatting, compilation, and the full test suite before changes are pushed.

### What's Next

The current suite focuses on unit testing. The next testing phase will introduce fuzz testing and invariant testing to explore a wider range of inputs and check that important contract rules continue to hold across different sequences of actions.

## Getting Started

To run PurchaseReward locally, you will need Git and Foundry installed on your machine.

### 1. Clone the Repository

```bash
git clone https://github.com/g4tigress/purchase-reward.git
cd purchase-reward
```

### 2. Install Dependencies

```bash
forge install
```

### 3. Build the Contract

```bash
forge build
```

### 4. Run the Tests

```bash
forge test
```

For more detailed test output:

```bash
forge test -vv
```

### 5. Format the Code

```bash
forge fmt
```

## Project Structure

The project follows the standard Foundry structure:

```text
purchase-reward/
├── src/
│   └── PurchaseReward.sol
├── test/
│   └── PurchaseReward.t.sol
├── script/
├── lib/
├── foundry.toml
└── README.md
```

- `src/PurchaseReward.sol` contains the main PurchaseReward smart contract.
- `test/PurchaseReward.t.sol` contains the Foundry unit tests for the contract.
- `script/` is reserved for deployment and other Foundry scripts.
- `lib/` contains project dependencies, including `forge-std`.
- `foundry.toml` contains the Foundry project configuration.
- `README.md` contains the project documentation.

## Project Status

The core PurchaseReward contract and its unit-test suite are complete.

### Completed

- product creation and management;
- product purchasing with ETH;
- purchase record keeping;
- full-price and discounted cashback rules;
- cashback requests and claims
