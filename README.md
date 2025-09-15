### Eco-Friendly Product Marketplace Smart Contract

A comprehensive Clarity smart contract for the Stacks blockchain that enables a decentralized marketplace focused on eco-friendly products with sustainability scoring and certification systems.

## Overview

This smart contract creates a marketplace where sellers can list eco-friendly products, buyers can purchase them with STX tokens, and the community can rate products based on both quality and environmental impact. The contract includes an eco-points reward system and certification verification to promote sustainable commerce.

## Key Features

### **Eco-Focused Commerce**

- **Eco-Score System**: Products rated 1-100 for environmental friendliness
- **Eco-Points Rewards**: Buyers earn points based on product eco-scores
- **Certification System**: Products can have verified eco-certifications
- **Verified Eco-Sellers**: Admin-verified sustainable sellers


### **Marketplace Functions**

- **Product Listings**: Sellers can list products with descriptions, prices, and stock
- **Secure Purchases**: STX-based transactions with automatic fee collection
- **Review System**: Dual rating system for product quality and eco-friendliness
- **Stock Management**: Real-time inventory tracking


### **User Management**

- **User Profiles**: Track eco-points, purchases, and seller ratings
- **Purchase History**: Complete transaction records
- **Seller Verification**: Admin-verified eco-friendly sellers


## Contract Structure

### Data Storage

- **Products**: Complete product information including eco-scores and certifications
- **User Profiles**: User data with eco-points and purchase history
- **Purchases**: Transaction records with timestamps
- **Reviews**: Product ratings and eco-ratings with comments
- **Certifications**: Eco-certification details with verification status


### Fee System

- Default marketplace fee: 2.5% of transaction value
- Fees collected by contract owner
- Admin-adjustable fee structure (max 10%)


## Key Functions

### For Buyers

- `register-user`: Create user profile
- `purchase-product`: Buy products with STX
- `add-review`: Rate products and eco-friendliness


### For Sellers

- `list-product`: Add new eco-friendly products
- `update-product-stock`: Manage inventory
- `add-eco-certification`: Submit certifications


### For Admins

- `verify-eco-certification`: Verify submitted certifications
- `verify-eco-seller`: Verify sustainable sellers
- `update-marketplace-fee`: Adjust marketplace fees


## Security Features

- **Input Validation**: Comprehensive checks for all user inputs
- **Authorization Controls**: Seller-only and admin-only functions
- **Error Handling**: Detailed error codes for different failure scenarios
- **Overflow Protection**: Safe arithmetic operations with bounds checking


## Error Codes

- `u100`: Owner-only function access denied
- `u101`: Resource not found
- `u102`: Insufficient funds
- `u103`: Unauthorized access
- `u104`: Invalid input parameters
- `u105`: Resource already exists


## Usage Example

1. **Register**: `(contract-call? .marketplace register-user "EcoSeller")`
2. **List Product**: `(contract-call? .marketplace list-product "Solar Panel" "High-efficiency solar panel" u1000000 u95 "Energy" u10)`
3. **Purchase**: `(contract-call? .marketplace purchase-product u1 u2)`
4. **Review**: `(contract-call? .marketplace add-review u1 u5 u5 "Excellent eco-friendly product!")`


This contract promotes sustainable commerce by incentivizing eco-friendly purchases through the points system while maintaining marketplace functionality and security standards.