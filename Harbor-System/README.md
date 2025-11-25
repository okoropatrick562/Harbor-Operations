# Port Management System (PMS) Smart Contract

## Overview

The Port Management System is a comprehensive blockchain-based smart contract built on the Stacks blockchain using Clarity. It provides a complete solution for managing maritime port operations including berth allocation, vessel registration, cargo tracking, booking management, and role-based access control with a full audit trail.

## Features

### Core Functionalities

- **Berth Management**: Create, update, and manage port berth infrastructure with detailed specifications
- **Vessel Registry**: Register and track vessels with IMO numbers, classifications, and real-time status
- **Cargo Tracking**: Manage cargo manifests with customs clearance, insurance, and status tracking
- **Booking System**: Reserve berths with time-slot management and fee calculation
- **Authority Management**: Role-based access control for port administrators
- **Audit Trail**: Complete logging of all operations for compliance and tracking
- **Emergency Controls**: Port-wide emergency pause and resume capabilities

### Security Features

- Owner-based access control
- Role-based authority system
- Comprehensive input validation
- Principal verification
- Operation auditing

## Architecture

### Data Structures

#### Berth Registry
Stores berth infrastructure information including:
- Name, capacity, and status
- Physical dimensions (length, width, water depth)
- Classification and hourly fees
- Assigned vessel tracking
- Creation and update timestamps

#### Vessel Registry
Maintains vessel information including:
- Name, IMO number, and owner
- Physical specifications (length, beam, draft, gross tonnage)
- Current status and berth assignment
- Arrival and departure times

#### Cargo Registry
Tracks cargo manifests with:
- Description, weight, volume, and classification
- Shipper and consignee information
- Vessel assignment and berth location
- Customs clearance status
- Insurance value and special handling instructions

#### Booking Registry
Manages berth reservations including:
- Berth and vessel associations
- Time slots (start and end times)
- Fee calculations
- Booking status and special requirements

#### Authority Registry
Controls access permissions with:
- Role assignments
- Permission levels
- Active status tracking

#### Audit Log Registry
Records all system operations with:
- Action type and entity details
- Performer identification
- Timestamps

## Constants and Configuration

### System Limits
- Maximum berth capacity: 10,000 units
- Booking duration: 1-168 hours
- Maximum dock fee: 1,000,000 units
- Maximum dimensions: 50,000 units
- Maximum weight: 1,000,000,000 units
- Maximum volume: 10,000,000 units
- Maximum insurance value: 1,000,000,000,000 units

### Status Codes

**Berth Status:**
- Available (1)
- Occupied (2)
- Maintenance (3)

**Vessel Status:**
- Docked (1)
- Anchored (2)
- Departed (3)

**Cargo Status:**
- Pending (1)
- Loading (2)
- Loaded (3)
- Unloading (4)
- Unloaded (5)
- Cleared (6)

**Booking Status:**
- Pending (1)
- Confirmed (2)
- Active (3)
- Completed (4)
- Cancelled (5)

## Public Functions

### Berth Management

**create-berth**
```clarity
(create-berth name capacity hourly-fee class depth length width)
```
Creates a new berth with specified infrastructure details. Requires admin access.

**update-berth-status**
```clarity
(update-berth-status berth-id new-status)
```
Updates the operational status of a berth. Requires admin access.

**assign-berth-to-vessel**
```clarity
(assign-berth-to-vessel berth-id vessel-id)
```
Assigns an available berth to a vessel. Requires admin access.

**release-berth-from-vessel**
```clarity
(release-berth-from-vessel berth-id)
```
Releases a berth from its assigned vessel. Requires admin access.

### Vessel Management

**register-vessel**
```clarity
(register-vessel name imo class length beam draft tonnage)
```
Registers a new vessel in the system. Available to all users.

**update-vessel-status**
```clarity
(update-vessel-status vessel-id new-status)
```
Updates vessel status. Requires vessel owner or admin access.

### Cargo Management

**create-cargo**
```clarity
(create-cargo desc wt vol class receiver vessel-id insurance instructions)
```
Creates a new cargo manifest entry. Available to all users.

**update-cargo-status**
```clarity
(update-cargo-status cargo-id new-status)
```
Updates cargo status. Requires shipper, consignee, or admin access.

**clear-customs-for-cargo**
```clarity
(clear-customs-for-cargo cargo-id)
```
Marks cargo as cleared through customs. Requires admin access.

### Booking Management

**create-berth-booking**
```clarity
(create-berth-booking berth-id vessel-id start-time end-time requirements)
```
Creates a berth reservation with time slot and fee calculation. Available to all users.

**update-booking-status**
```clarity
(update-booking-status booking-id new-status)
```
Updates booking status. Requires booker or admin access.

### Authority Management

**add-port-authority**
```clarity
(add-port-authority authority role permission)
```
Adds a new port authority with specified role and permissions. Requires owner access.

**remove-port-authority**
```clarity
(remove-port-authority authority)
```
Removes a port authority. Requires owner access.

**update-authority-active-status**
```clarity
(update-authority-active-status authority is-active)
```
Updates authority active status. Requires owner access.

### Port Control

**set-port-operational-status**
```clarity
(set-port-operational-status status)
```
Sets the port operational status. Requires owner access.

**pause-all-port-operations**
```clarity
(pause-all-port-operations)
```
Emergency pause of all port operations. Requires owner access.

**resume-all-port-operations**
```clarity
(resume-all-port-operations)
```
Resumes port operations after pause. Requires owner access.

**emergency-release-berth-from-use**
```clarity
(emergency-release-berth-from-use berth-id)
```
Emergency release of a berth. Requires owner access.

## Read-Only Functions

### Detail Queries
- `get-berth-details`: Retrieve complete berth information
- `get-vessel-details`: Retrieve complete vessel information
- `get-cargo-details`: Retrieve complete cargo information
- `get-booking-details`: Retrieve complete booking information
- `get-authority-details`: Retrieve authority information
- `get-audit-log-entry`: Retrieve audit log entry

### Status Queries
- `get-port-operational-stats`: Get comprehensive port statistics
- `is-berth-available-for-use`: Check berth availability
- `is-principal-authorized`: Check if principal has authorization
- `get-berth-occupancy-info`: Get berth occupancy details
- `get-vessel-berth-assignment`: Get vessel location and berth
- `get-cargo-status-summary`: Get cargo summary information

## Error Codes

- 100: Unauthorized access
- 101: Berth not found
- 102: Berth already occupied
- 103: Berth not occupied
- 104: Invalid vessel ID
- 105: Vessel already exists
- 106: Vessel not found
- 107: Cargo not found
- 108: Cargo already exists
- 109: Invalid cargo status
- 110: Berth already exists
- 111: Insufficient berth capacity
- 112: Invalid time slot
- 113: Booking not found
- 114: Booking already exists
- 115: Invalid booking status
- 116: Invalid input
- 117: Invalid dimensions
- 118: Invalid fee
- 119: Invalid weight
- 120: Invalid volume
- 121: Authority already exists
- 122: Authority not found

## Access Control

### Owner
- Contract deployer
- Full administrative access
- Can manage authorities
- Emergency controls

### Authorities
- Assigned by owner
- Role-based permissions
- Can be activated/deactivated
- Administrative functions access

### Vessel Owners
- Can update their vessel status
- Can create cargo entries
- Can create bookings

### All Users
- Can register vessels
- Can create cargo entries
- Can create bookings
- Read-only access to public data

## Usage Examples

### Registering a Vessel
```clarity
(contract-call? .pms register-vessel 
  "MV Ocean Star" 
  "IMO9876543" 
  "Container Ship" 
  u300 
  u45 
  u15 
  u50000)
```

### Creating a Berth
```clarity
(contract-call? .pms create-berth 
  "Berth A1" 
  u5000 
  u100 
  "Container" 
  u15 
  u350 
  u50)
```

### Making a Booking
```clarity
(contract-call? .pms create-berth-booking 
  u1 
  u1 
  u1000 
  u1024 
  "Refrigerated cargo requires power")
```

## Audit Trail

All operations are logged in the audit registry with:
- Action type identifier
- Entity ID and category
- Performing principal
- Detailed description
- Timestamp

This ensures complete traceability and compliance with maritime regulations.

## Best Practices

1. **Always validate inputs** before calling functions
2. **Check authorization** requirements for each function
3. **Monitor berth capacity** before assignments
4. **Track booking time slots** to avoid conflicts
5. **Maintain audit logs** for regulatory compliance
6. **Use emergency functions** only when necessary
7. **Regularly review authority access** for security