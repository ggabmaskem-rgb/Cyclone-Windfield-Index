# Cyclone Windfield Index

## Overview

Cyclone Windfield Index is a parametric insurance solution built on the Stacks blockchain using Clarity smart contracts. This system provides automated cover for tropical cyclone wind speed exceedance over insured assets, enabling transparent and efficient parametric insurance payouts based on verifiable wind speed data.

## Project Description

This project implements a parametric cover system for tropical cyclone wind speed exceedance over insured assets. The smart contracts work together to:

1. **Model Wind Fields** - Track tropical cyclones using best-track data and parametric wind field modeling
2. **Map Asset Exposure** - Perform spatial joins of insured asset locations with cyclone wind swaths
3. **Calculate Payouts** - Determine tiered payouts based on peak 3-second gust thresholds at asset locations

## System Architecture

The system consists of three interconnected smart contracts:

### 1. Windfield Oracle
**Purpose**: Best-track plus parametric wind field modeling to grid

This contract serves as the oracle for cyclone wind data, storing and managing:
- Cyclone tracking information (coordinates, timestamps, intensity)
- Parametric wind field models
- Grid-based wind speed data
- Authorization controls for data providers

### 2. Exposure Footprint
**Purpose**: Spatial join of asset locations with wind swaths

This contract manages insured asset exposure:
- Asset location registration (latitude/longitude)
- Asset metadata and insured values
- Spatial matching of assets with cyclone paths
- Exposure calculations based on wind field data

### 3. Gust Exceedance Payouts
**Purpose**: Tiered payouts based on peak 3-sec gust thresholds

This contract handles the payout logic:
- Define payout tiers based on gust speed thresholds
- Calculate payouts for affected assets
- Process claims and distributions
- Track payout history and remaining coverage

## Use Cases

### Parametric Insurance Coverage
Property owners and businesses in cyclone-prone regions can purchase parametric insurance coverage that automatically pays out when wind speeds exceed predefined thresholds at their asset locations.

### Automated Claims Processing
Claims are processed automatically based on objective wind speed data, eliminating lengthy claims adjustment processes and reducing operational costs.

### Risk Management
Insurers can better model and manage their cyclone risk exposure by mapping insured assets against historical and real-time cyclone data.

## Key Features

- **Transparent**: All payout logic and data sources are visible on-chain
- **Automated**: Payouts trigger automatically when thresholds are exceeded
- **Objective**: Based on verifiable wind speed measurements
- **Efficient**: Eliminates manual claims assessment and processing
- **Scalable**: Grid-based modeling enables coverage of large geographic areas

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js (for testing dependencies)
- Basic understanding of Clarity and smart contracts

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Cyclone-Windfield-Index

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
clarinet test
```

## Contract Interactions

### Registering Assets
Asset owners register their properties with location coordinates and insured values through the `exposure-footprint` contract.

### Recording Cyclone Data
Authorized oracles submit cyclone tracking and wind field data to the `windfield-oracle` contract.

### Processing Payouts
When wind speeds exceed thresholds at asset locations, the `gust-exceedance-payouts` contract calculates and processes payouts based on the tiered structure.

## Security Considerations

- Only authorized principals can submit cyclone data
- Asset registration includes ownership verification
- Payout calculations are deterministic and auditable
- Contract functions include appropriate validation checks

## Future Enhancements

- Integration with external weather data APIs
- Multi-peril coverage expansion
- Reinsurance pool mechanisms
- Mobile app for asset registration and claims tracking

## License

MIT License

## Contributing

Contributions are welcome! Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Documentation updates

## Contact

For questions or support, please open an issue in the repository.

---

*This project demonstrates the power of blockchain-based parametric insurance for natural catastrophe coverage.*
