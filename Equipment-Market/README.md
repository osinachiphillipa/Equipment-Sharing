# Equipment Tokenization and Peer-to-Peer Rental Platform

## Overview

This smart contract provides a decentralized platform for tokenizing physical equipment assets and facilitating peer-to-peer rentals on the Stacks blockchain. The contract enables asset owners to create fractional ownership structures, automate rental agreements, and manage payments through built-in escrow services.

## Core Features

### Asset Tokenization
- Register physical equipment as blockchain tokens
- Create fractional ownership through token distribution
- Track asset metadata including title, description, category, and pricing
- Monitor asset status and availability in real-time

### Rental Management
- Create automated rental agreements with defined durations
- Escrow-based deposit system for security
- Automated payment processing between renters and owners
- Multiple rental statuses: active, completed, cancelled, and defaulted

### Financial Operations
- Built-in account balance system for users
- STX deposit and withdrawal functionality
- Platform fee collection mechanism
- Transparent payment tracking and history

### Reputation System
- Asset rating functionality with 1-5 star scale
- Aggregate rating calculations
- Review count tracking for transparency

### Administrative Controls
- Multi-administrator support
- Asset maintenance mode
- Configurable platform fees
- Emergency intervention capabilities

## Contract Architecture

### Data Structures

**Asset Registry**
Stores comprehensive equipment information including owner, pricing, status, and financial history.

**Rental Agreements**
Maintains active and historical rental data with payment tracking and status management.

**Token System**
Implements fractional ownership through token balances and supply tracking.

**Account Balances**
Internal ledger for user STX balances within the platform.

**Payment Records**
Detailed transaction history for audit and compliance purposes.

**Rating System**
Aggregate scoring mechanism for asset reputation management.

## Key Functions

### Asset Management

**register-asset**
```clarity
(register-asset title description category daily-rate deposit initial-tokens)
```
Creates a new equipment asset with specified parameters and mints initial ownership tokens.

**update-asset-status**
```clarity
(update-asset-status asset-id new-status)
```
Updates asset availability status. Only callable by asset owner.

**set-maintenance-mode**
```clarity
(set-maintenance-mode asset-id)
```
Places asset into maintenance status, preventing new rentals.

### Rental Operations

**create-rental**
```clarity
(create-rental asset-id duration)
```
Initiates a new rental agreement with automatic payment and deposit processing.

**complete-rental**
```clarity
(complete-rental rental-id)
```
Finalizes rental agreement and returns deposit to renter.

**cancel-rental**
```clarity
(cancel-rental rental-id)
```
Terminates active rental with deposit penalty distribution between parties.

### Token Operations

**transfer-tokens**
```clarity
(transfer-tokens asset-id recipient amount)
```
Transfers fractional ownership tokens between users.

### Financial Functions

**deposit-to-account**
```clarity
(deposit-to-account amount)
```
Deposits STX into user's platform account for rental payments.

**withdraw-from-account**
```clarity
(withdraw-from-account amount)
```
Withdraws available STX balance from platform account.

### Reputation System

**rate-asset**
```clarity
(rate-asset asset-id rating)
```
Submits a rating (1-5) for an asset, updating aggregate scores.

### Read-Only Functions

- `get-asset-details`: Retrieve complete asset information
- `get-rental-details`: Fetch rental agreement data
- `get-token-balance`: Check token holdings for specific asset
- `get-total-supply`: View total token supply for asset
- `get-account-balance`: Query user's platform balance
- `get-asset-rating`: Access rating information
- `calculate-rental-cost`: Compute total cost based on rate and duration
- `is-rental-expired`: Check if rental period has ended

## Status Codes

### Asset Status
- `ASSET-STATUS-AVAILABLE` (0): Ready for rental
- `ASSET-STATUS-RENTED` (1): Currently under rental agreement
- `ASSET-STATUS-MAINTENANCE` (2): Temporarily unavailable
- `ASSET-STATUS-RETIRED` (3): Permanently removed from platform

### Rental Status
- `RENTAL-STATUS-ACTIVE` (0): Ongoing rental agreement
- `RENTAL-STATUS-COMPLETED` (1): Successfully finished rental
- `RENTAL-STATUS-CANCELLED` (2): Terminated before completion
- `RENTAL-STATUS-DEFAULTED` (3): Failed payment or breach

### Payment Status
- `PAYMENT-STATUS-PENDING` (0): Awaiting payment
- `PAYMENT-STATUS-COMPLETED` (1): Payment processed
- `PAYMENT-STATUS-LATE` (2): Overdue payment

## Error Codes

- `ERR-UNAUTHORIZED-ACCESS` (100): Insufficient permissions
- `ERR-ASSET-NOT-FOUND` (101): Invalid asset ID
- `ERR-ASSET-ALREADY-EXISTS` (102): Duplicate asset registration
- `ERR-INSUFFICIENT-BALANCE` (103): Inadequate funds
- `ERR-ACTIVE-RENTAL-EXISTS` (104): Asset currently rented
- `ERR-RENTAL-PERIOD-ENDED` (105): Rental duration expired
- `ERR-PAYMENT-AMOUNT-INVALID` (106): Invalid payment value
- `ERR-DURATION-INVALID` (107): Invalid rental period
- `ERR-PAYMENT-OVERDUE` (108): Late payment detected
- `ERR-ASSET-NOT-AVAILABLE` (109): Asset unavailable for rental
- `ERR-STATUS-INVALID` (110): Invalid status code
- `ERR-INPUT-VALIDATION-FAILED` (111): Input validation error

## Configuration Parameters

### Platform Fee
Default: 250 basis points (2.5%)
Adjustable by contract owner via `set-platform-fee`

### Maximum Rental Period
Default: 31,536,000 blocks (approximately 1 year)

## Security Features

- Owner-only functions protected by authorization checks
- Multi-level administrative access control
- Input validation on all user-provided data
- Escrow system for deposit protection
- Balance verification before transfers
- Status verification for state-changing operations

## Usage Workflow

### For Asset Owners

1. Register equipment using `register-asset`
2. Receive initial ownership tokens
3. Set appropriate daily rates and deposit requirements
4. Monitor rental requests and earnings
5. Update asset status as needed
6. Withdraw accumulated earnings

### For Renters

1. Deposit STX into platform account
2. Browse available assets
3. Create rental agreement for desired duration
4. Complete rental to receive deposit refund
5. Rate the asset after use

### For Administrators

1. Monitor platform operations
2. Intervene in disputes via `cancel-rental`
3. Set assets to maintenance mode when needed
4. Adjust platform fees as required