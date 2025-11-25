# Humanitarian Aid Distribution System Smart Contract

## Overview

A transparent blockchain-based system for managing refugee registration, resource allocation, donation tracking, and aid distribution with built-in verification and accountability measures. This Clarity smart contract enables secure, auditable humanitarian aid operations on the Stacks blockchain.

## Features

- Refugee beneficiary registration and profile management
- Identity verification and eligibility assessment
- Resource inventory tracking and allocation
- Donation processing with transparency
- Personnel authorization and role management
- Aid distribution with needs-based adjustments
- Delivery confirmation and tracking
- System-wide statistics and reporting

## Core Concepts

### Beneficiary Management

Registered refugees maintain profiles containing personal information, registration timestamps, verification status, urgency priority levels, and cumulative aid received. Each beneficiary receives a unique ID upon registration.

### Resource Categories

The system supports five resource types:
- Food
- Shelter
- Medical
- Education
- Clothing

### Personnel Authorization

Verified personnel can approve aid distributions and confirm deliveries. The system maintains a registry of authorized personnel with their assigned roles and authorization timestamps.

### Donation System

Donors contribute resources which are converted to STX amounts based on resource type pricing. All donations are recorded with donor information, timestamps, and optional donor messages for transparency.

## Data Structures

### Refugee Beneficiaries Map
Stores complete beneficiary profiles including wallet address, full name, age, family size, location, registration date, verification status, urgency priority, and total aid received.

### Resource Inventory Map
Maintains available quantity, allocated quantity, and cost per unit for each supported resource category.

### Aid Allocations Map
Records individual allocations linking beneficiaries to specific resources, including allocation timestamp, distribution status, and approving personnel.

### Donation Records Map
Maintains comprehensive donation ledger with donor address, donation amount, resource category, timestamp, and optional donor message.

### Verified Personnel Map
Registry of authorized personnel with their assigned roles and authorization timestamps.

## Public Functions

### Beneficiary Management

**register-beneficiary**
Registers a new refugee beneficiary in the aid distribution system. Validates input data including name length, age limits, family size, location, and urgency priority level. Returns assigned beneficiary ID.

**verify-beneficiary**
Confirms a beneficiary's identity and eligibility for aid. Only authorized personnel can verify. Prevents double verification.

**get-beneficiary-profile**
Read-only function retrieving complete profile information for a registered beneficiary.

### Resource Management

**setup-resource-category**
Initializes a resource category in the inventory system with initial quantity and cost per unit. Only contract administrator can set up resource categories.

**get-inventory-status**
Read-only function retrieving current inventory status including available quantity, allocated quantity, and cost per unit for a specific resource category.

### Donation Processing

**contribute-resources**
Processes resource donations from contributors. Validates donation quantity and calculates STX transfer based on resource pricing. Updates inventory and records donation details. Returns donation ID.

**get-donation-record**
Read-only function retrieving details of a specific donation transaction including donor address, amount, resource category, and timestamp.

### Aid Distribution

**distribute-aid**
Allocates resources to verified beneficiaries. Implements needs-based adjustments based on urgency priority and family size. Only authorized personnel can distribute aid. Requires beneficiary verification.

**confirm-aid-delivery**
Confirms physical delivery of allocated resources to beneficiary. Updates distribution status to "distributed". Only authorized personnel can confirm delivery.

**get-allocation-record**
Read-only function retrieving allocation record for a specific beneficiary and resource including quantity, timestamp, status, and approver.

### Personnel Management

**authorize-personnel**
Grants authorization to personnel for aid approval and verification. Only contract administrator can authorize personnel. Stores role and authorization timestamp.

**revoke-personnel-authorization**
Revokes personnel authorization for aid approval. Only contract administrator can revoke authorization.

**check-personnel-authorization**
Read-only function checking if a principal has personnel authorization.

### System Management

**toggle-system-pause**
Toggles system pause state for emergency maintenance. Only contract administrator can toggle pause state.

**get-system-status**
Read-only function checking current system operational status.

**get-system-statistics**
Read-only function retrieving comprehensive system statistics including total donations, registered beneficiaries, allocations, and next ID values.

**get-supported-resources**
Read-only function retrieving list of all supported resource categories.

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| u1001 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required authorization |
| u1002 | ERR-REFUGEE-NOT-FOUND | Specified refugee beneficiary does not exist |
| u1003 | ERR-REFUGEE-ALREADY-REGISTERED | Beneficiary already exists in system |
| u1004 | ERR-INVALID-RESOURCE-TYPE | Resource type not supported by system |
| u1005 | ERR-INSUFFICIENT-RESOURCES | Insufficient resources available for allocation |
| u1006 | ERR-INVALID-AMOUNT | Invalid amount provided |
| u1007 | ERR-DONATION-FAILED | Donation transfer failed |
| u1008 | ERR-ALREADY-VERIFIED | Beneficiary already verified |
| u1009 | ERR-NOT-VERIFIED | Beneficiary not verified for aid |
| u1010 | ERR-INVALID-PRIORITY-LEVEL | Priority level outside valid range |
| u1011 | ERR-RESOURCE-LIMIT-EXCEEDED | Resource limit exceeded |
| u1012 | ERR-INVALID-INPUT | Invalid input provided |
| u1013 | ERR-INVALID-STRING-LENGTH | String input length outside valid range |
| u1014 | ERR-INVALID-AGE | Age value invalid |
| u1015 | ERR-INVALID-FAMILY-SIZE | Family size value invalid |

## Validation Rules

### Input Constraints

- Full Name: 1-50 characters
- Location: 1-100 characters
- Personnel Role: 1-20 characters
- Donor Message: maximum 200 characters
- Age: 1-120 years
- Family Size: 1-50 persons
- Requested Amounts: 1-1,000,000 units
- Urgency Priority: 1-5 levels
- Minimum Donation Amount: 1,000,000 microSTX
- Maximum Resource Allocation: 10,000,000 units per allocation

### Allocation Adjustments

Aid allocations are adjusted based on beneficiary circumstances:
- High urgency (level 4-5): 2x base quantity
- Large family (size > 3): 2x base quantity
- Multipliers combine multiplicatively for beneficiaries meeting both criteria

## Deployment

1. Deploy the smart contract to the Stacks blockchain
2. Initialize resource categories with setup-resource-category
3. Authorize personnel using authorize-personnel
4. Register beneficiaries using register-beneficiary
5. Verify beneficiaries using verify-beneficiary
6. Process donations using contribute-resources
7. Distribute aid using distribute-aid
8. Confirm deliveries using confirm-aid-delivery

## Security Features

- Role-based access control restricting administrative functions
- Personnel authorization requirement for aid approvals and deliveries
- Beneficiary verification requirement before aid distribution
- Input validation for all user-provided data
- Emergency pause functionality for system maintenance
- Complete audit trail of all transactions and allocations
- STX transfer security for donation processing

## System Statistics

The contract tracks:
- Total donations in microSTX
- Number of registered beneficiaries
- Number of aid allocations processed
- Next beneficiary ID to be assigned
- Next donation ID to be assigned
- Current system pause state