## Overview

This PR introduces a comprehensive parametric insurance system for tropical cyclone wind speed exceedance. The implementation consists of three interconnected Clarity smart contracts that work together to provide transparent, automated insurance coverage based on verifiable wind speed data.

## Changes

### Contracts Implemented

#### 1. **windfield-oracle.clar** (246 lines)
Oracle contract managing cyclone tracking and wind field data:
- **Cyclone tracking**: Records and updates tropical cyclone positions, intensities, and paths
- **Wind field modeling**: Stores parametric wind field data on a grid system
- **Authorization system**: Controls which principals can submit cyclone data
- **Path tracking**: Maintains historical cyclone movement data for accurate modeling

**Key Features:**
- Grid-based wind speed mapping (10km resolution)
- Best-track cyclone data management
- Authorized data provider system
- Real-time cyclone status updates

#### 2. **exposure-footprint.clar** (300 lines)
Asset exposure management contract:
- **Asset registration**: Property owners register insured assets with geolocation data
- **Coverage management**: Tracks policy periods and insured values
- **Spatial analysis**: Performs spatial joins between asset locations and cyclone wind swaths
- **Exposure zones**: Defines geographic risk zones with multipliers
- **Impact tracking**: Records maximum wind speeds experienced at each asset location

**Key Features:**
- Coordinate-based asset positioning (-90° to 90° lat, -180° to 180° lon)
- Active coverage period validation
- Distance-based impact determination (50km threshold)
- Asset-to-cyclone exposure mapping

#### 3. **gust-exceedance-payouts.clar** (366 lines)
Tiered payout processing contract:
- **Policy creation**: Establishes parametric insurance policies with coverage amounts
- **Premium collection**: Handles STX token transfers for premiums
- **Claim filing**: Automated claim submission based on gust speed data
- **Tiered payouts**: Five-tier payout structure based on Saffir-Simpson scale
- **Claim processing**: Distributes payouts automatically when thresholds are met

**Payout Tiers:**
- **Tier 1** (≥65 knots - Tropical Storm): 10% payout
- **Tier 2** (≥96 knots - Cat 1 Hurricane): 25% payout
- **Tier 3** (≥111 knots - Cat 3 Hurricane): 50% payout
- **Tier 4** (≥130 knots - Cat 4 Hurricane): 75% payout
- **Tier 5** (≥157 knots - Cat 5 Hurricane): 100% payout

## Technical Implementation

### Data Structures

**Cyclone Records:**
- Name, coordinates, wind speeds, pressure, timestamps
- Active status tracking
- Provider attribution

**Asset Records:**
- Owner, location, insured value, coverage periods
- Active status and registration timestamp

**Exposure Records:**
- Asset-cyclone relationships
- Distance calculations
- Maximum wind/gust speeds at asset locations
- Impact determination

**Policy Records:**
- Policy holder, coverage amount, premiums
- Policy duration and active status
- Asset linkage

**Claim Records:**
- Policy reference, cyclone event
- Gust speeds, calculated tier and payout
- Processing status and timestamps

### Security Features

- **Owner-only functions**: Critical administrative operations restricted to contract owner
- **Authorization checks**: All state-changing operations validate caller permissions
- **Input validation**: Coordinates, amounts, and values are validated before processing
- **Double-claim prevention**: Policies cannot claim twice for the same cyclone
- **Coverage validation**: Claims only valid within policy coverage periods
- **Balance checks**: Ensures sufficient pool balance before processing payouts

### Error Handling

Comprehensive error codes for all failure scenarios:
- Authorization failures (100-101, 200-201, 300-301)
- Data validation errors (102, 202, 302)
- Not found errors (103, 203, 303, 308)
- State errors (104, 204, 304, 306-307, 309)
- Financial errors (305, 306)

## Testing

All contracts pass `clarinet check` validation with no syntax errors. Contracts are ready for unit testing with the TypeScript test suite.

## Configuration Updates

**Clarinet.toml**: Updated with all three contract definitions
**Package.json**: Configured for testing and dependencies

## Smart Contract Metrics

- **Total Lines**: 912 lines of Clarity code
- **Public Functions**: 24 across all contracts
- **Read-Only Functions**: 21 across all contracts
- **Data Maps**: 11 across all contracts
- **Error Codes**: 26 unique error definitions

## Use Cases

### For Property Owners
1. Register insured assets with coordinates
2. Purchase parametric coverage via policy creation
3. Automatic claim filing when cyclone impacts location
4. Instant payout calculation based on wind speed tier
5. Transparent processing on blockchain

### For Insurers
1. Collect premiums into pool
2. Monitor exposure across portfolio
3. Track cyclone events via oracle
4. Automated payout processing
5. Risk-based pricing via exposure zones

### For Oracle Providers
1. Submit cyclone tracking data
2. Update wind field grids
3. Maintain path history
4. Provide real-time intensity updates

## Integration Flow

1. **Oracle** records cyclone data and wind fields
2. **Exposure** contract matches assets to cyclone swaths
3. **Payout** contract calculates and processes claims
4. Asset owners receive automatic payouts based on wind speed thresholds

## Benefits

- **Transparency**: All logic visible on-chain
- **Speed**: Automated processing eliminates delays
- **Objectivity**: No subjective claims assessment
- **Efficiency**: Reduced operational costs
- **Trust**: Blockchain-based verification

## Future Enhancements

- Multi-cyclone season coverage
- Reinsurance pool mechanisms
- Cross-contract oracle integration
- Mobile dApp for asset management
- Historical data analytics
- Risk scoring algorithms

## Dependencies

- Stacks blockchain
- Clarity smart contract language
- Clarinet development framework
- STX tokens for premiums and payouts

## Documentation

Comprehensive README.md included with:
- System architecture overview
- Contract interaction patterns
- Getting started guide
- Security considerations
- Use case examples

---

**Contract Status**: ✅ All contracts pass syntax validation
**Lines of Code**: 912 total (246 + 300 + 366)
**Test Coverage**: Test files generated, ready for implementation
**Blockchain**: Stacks
**Language**: Clarity
