# Farm-to-Table Food Tracking Smart Contract

A comprehensive Clarity smart contract for tracking food products through the entire supply chain—from farm to consumer—ensuring transparency, traceability, and food safety.

## 📋 Overview

This smart contract provides a complete food tracking system that enables:
- Full supply chain visibility from harvest to purchase
- Multi-stakeholder authentication and authorization
- Quality assurance through temperature monitoring
- Consumer ratings and feedback
- Expiry date management for food safety

## 🏗️ Architecture

### Supply Chain Stages

The contract tracks products through 6 distinct stages:

1. **Farm** (Stage 1) - Initial harvest and registration
2. **Processing** (Stage 2) - Food processing and packaging
3. **Warehouse** (Stage 3) - Storage and inventory management
4. **Distribution** (Stage 4) - Transportation to retailers
5. **Retail** (Stage 5) - Store shelves, ready for consumer purchase
6. **Sold** (Stage 6) - Purchased by end consumer

### Key Features

- ✅ **Authorization System**: Only registered handlers can manage products
- ✅ **Product Registration**: Comprehensive metadata including origin, dates, certifications
- ✅ **Stage Progression**: Sequential tracking with audit trails
- ✅ **Temperature Monitoring**: Optional temperature logging for cold chain compliance
- ✅ **Expiry Management**: Automatic validation against expiry dates
- ✅ **Consumer Ratings**: 5-star rating system with average calculation
- ✅ **Organic Certification**: Track organic status and certifications
- ✅ **Transfer Management**: Secure product transfers between authorized parties

## 🔧 Core Functions

### Admin Functions

#### `register-handler`
Register a new authorized handler (farmer, processor, distributor, or retailer).

```clarity
(register-handler 
  handler-principal 
  "Handler Name" 
  "farmer")
```

**Parameters:**
- `handler`: Principal address to authorize
- `name`: Handler's name (max 50 chars)
- `role`: Role type (e.g., "farmer", "processor", "distributor", "retailer")

**Requirements:**
- Only contract owner can call
- Handler must not already exist

---

#### `deactivate-handler`
Deactivate an authorized handler.

```clarity
(deactivate-handler handler-principal)
```

**Requirements:**
- Only contract owner can call
- Handler must exist

---

### Product Management Functions

#### `register-product`
Register a new food product at the farm stage.

```clarity
(register-product 
  "Organic Tomatoes"
  "Green Valley Farm, CA"
  u1000     ;; harvest block height
  u2000     ;; expiry block height
  "Vegetables"
  u500      ;; quantity
  "kg"
  true      ;; is-organic
  "USDA Organic, Non-GMO")
```

**Parameters:**
- `name`: Product name (max 50 chars)
- `origin`: Farm/origin location (max 100 chars)
- `harvest-date`: Block height of harvest
- `expiry-date`: Block height of expiration
- `category`: Product category (max 30 chars)
- `quantity`: Amount available
- `unit`: Unit of measurement (max 10 chars)
- `is-organic`: Boolean for organic status
- `certifications`: Certification details (max 200 chars)

**Returns:** Product ID (uint)

**Requirements:**
- Caller must be authorized handler
- All string fields must be non-empty
- Expiry date must be after harvest date
- Quantity must be greater than 0

---

#### `update-product-stage`
Move product to the next stage in the supply chain.

```clarity
(update-product-stage 
  u1                    ;; product-id
  u2                    ;; new stage (processing)
  "Processing Plant A"
  (some 4)              ;; temperature in celsius
  "Quality check passed")
```

**Parameters:**
- `product-id`: ID of the product
- `new-stage`: New stage number (1-6)
- `location`: Current location (max 100 chars)
- `temperature`: Optional temperature reading
- `notes`: Stage notes (max 200 chars)

**Requirements:**
- Caller must be authorized handler
- Product must exist and be active
- Product must not be expired
- New stage must be sequential (can't skip stages)
- Location and notes must be non-empty

---

#### `transfer-product`
Transfer product ownership to another authorized handler.

```clarity
(transfer-product u1 new-holder-principal)
```

**Parameters:**
- `product-id`: ID of the product
- `new-holder`: Principal of the new holder

**Requirements:**
- Caller must be current holder
- New holder must be authorized
- Product must be active

---

### Consumer Functions

#### `purchase-product`
Purchase a product at the retail stage.

```clarity
(purchase-product u1 u10)  ;; product-id, quantity
```

**Parameters:**
- `product-id`: ID of the product
- `qty`: Quantity to purchase

**Requirements:**
- Product must be at retail stage
- Product must not be expired
- Sufficient quantity must be available
- Quantity must be greater than 0

**Effects:**
- Reduces product quantity
- Marks product as sold if entire quantity purchased
- Records purchase in consumer's history

---

#### `rate-product`
Rate a purchased product (1-5 stars).

```clarity
(rate-product u1 u5)  ;; product-id, rating
```

**Parameters:**
- `product-id`: ID of the product
- `rating`: Rating from 1 to 5

**Requirements:**
- Caller must have purchased the product
- Product must not have been rated already by this consumer
- Rating must be between 1 and 5

**Effects:**
- Updates product's average rating
- Marks purchase as rated

---

## 📖 Read-Only Functions

### `get-product`
Retrieve complete product information.

```clarity
(get-product u1)
```

**Returns:** Product data or none

---

### `get-supply-chain-stage`
Get details of a specific stage in the product's journey.

```clarity
(get-supply-chain-stage u1 u3)  ;; product-id, stage
```

**Returns:** Stage log data including handler, timestamp, location, temperature, and notes

---

### `get-handler-info`
Get information about an authorized handler.

```clarity
(get-handler-info handler-principal)
```

**Returns:** Handler name, role, active status, and registration date

---

### `get-product-rating`
Get rating statistics for a product.

```clarity
(get-product-rating u1)
```

**Returns:** Total ratings, sum of ratings, and average rating

---

### `get-purchase-info`
Get consumer's purchase information for a specific product.

```clarity
(get-purchase-info consumer-principal u1)
```

**Returns:** Purchase date, quantity, and rating status

---

### `get-current-product-nonce`
Get the current product counter.

```clarity
(get-current-product-nonce)
```

**Returns:** Last assigned product ID

---

### `is-product-expired`
Check if a product has expired.

```clarity
(is-product-expired u1)
```

**Returns:** Boolean indicating expiration status

---

### `is-authorized`
Check if a principal is an authorized handler.

```clarity
(is-authorized handler-principal)
```

**Returns:** Boolean indicating authorization status

---

## 🔐 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Only contract owner can perform this action |
| u101 | `err-not-found` | Resource not found |
| u102 | `err-unauthorized` | Caller is not authorized |
| u103 | `err-invalid-stage` | Invalid stage transition |
| u104 | `err-already-exists` | Resource already exists |
| u105 | `err-expired` | Product has expired |
| u106 | `err-invalid-data` | Invalid input data |

## 📊 Data Structures

### Products Map
Stores complete product information with current status.

### Supply Chain Log Map
Maintains historical records of each stage transition with verification.

### Authorized Handlers Map
Tracks all registered supply chain participants.

### Product Ratings Map
Aggregates consumer ratings for quality tracking.

### Consumer Purchases Map
Records all consumer transactions for purchase history.

## 🚀 Deployment Guide

1. **Deploy Contract**: Deploy to Stacks blockchain using Clarinet or Stacks CLI
2. **Register Handlers**: Contract owner registers all supply chain participants
3. **Start Tracking**: Farmers begin registering products
4. **Monitor Supply Chain**: Track products through each stage
5. **Enable Purchases**: Products reach retail and become available to consumers

## 🔍 Use Cases

- **Food Safety Compliance**: Track temperature and handling throughout cold chain
- **Organic Verification**: Verify organic certifications and origin
- **Recall Management**: Quickly identify affected batches and distribution
- **Quality Assurance**: Monitor ratings and identify quality issues
- **Supply Chain Optimization**: Analyze bottlenecks and timing
- **Consumer Transparency**: Provide complete product journey information

## 🛡️ Security Features

- ✅ Input validation on all user-supplied data
- ✅ Authorization checks on all state-changing functions
- ✅ Expiry date validation to prevent sale of expired products
- ✅ Sequential stage progression to prevent fraud
- ✅ Owner-only administrative functions
- ✅ Immutable audit trail for compliance

## 📝 Best Practices

1. **Register handlers first** before any product operations
2. **Use descriptive names** for locations and notes to improve traceability
3. **Include temperature data** for perishable items requiring cold chain
4. **Update stages promptly** to maintain real-time tracking
5. **Encourage consumer ratings** to improve product quality
6. **Monitor expiry dates** to prevent waste and ensure safety
