# Decentralized Fisheries Insurance

Parametric microinsurance for small-scale fisheries using satellite sea-state data.

## Overview

The Decentralized Fisheries Insurance system provides automated, parametric insurance coverage for small-scale fishermen who face weather-related risks. By leveraging satellite data on sea conditions, the system automatically triggers payouts when dangerous conditions prevent fishing trips, eliminating the need for manual claims processing.

## Problem Statement

Small-scale fisheries operate under significant environmental uncertainty:

- **Weather Risk**: Storms, high winds, and rough seas make fishing dangerous or impossible
- **Income Volatility**: Lost fishing days mean no income for fishermen and their families
- **Limited Access**: Traditional insurance is often unavailable or unaffordable for small-scale operators
- **Claims Friction**: Manual insurance claims are slow, expensive, and require extensive documentation

## Solution

This system addresses these challenges through blockchain-based parametric insurance:

1. **Real-Time Data**: Integration with satellite-based sea-state oracles providing wave height, wind speed, and storm tracking
2. **Automated Triggers**: Smart contracts automatically detect dangerous conditions and process claims
3. **Trip Bonding**: Fishermen bond their trips at departure, enabling automatic compensation for weather-related cancellations
4. **Instant Payouts**: When parametric thresholds are exceeded, payouts are triggered immediately without manual review
5. **Transparency**: All policies, triggers, and payouts are recorded on-chain for full auditability

## Architecture

### Smart Contracts

#### 1. Sea State Oracle Integration (`sea-state-oracle-integration.clar`)

Manages the integration with satellite data sources providing real-time ocean conditions:

- **Wave Height Monitoring**: Tracks significant wave height in meters
- **Wind Speed Tracking**: Records wind velocity data
- **Storm Detection**: Identifies and tracks storm systems
- **Data Validation**: Ensures oracle data integrity and freshness
- **Historical Records**: Maintains condition history for analysis

#### 2. Trip Bonding and Payouts (`trip-bonding-and-payouts.clar`)

Handles policy creation, trip registration, and automatic claim settlements:

- **Policy Management**: Create and manage insurance policies with custom parameters
- **Trip Registration**: Fishermen register trips with location and timing details
- **Parametric Triggers**: Define thresholds for wave height, wind speed, and other conditions
- **Automatic Claims**: Claims are automatically processed when conditions exceed thresholds
- **Payout Distribution**: Instant compensation delivery to affected policyholders
- **Premium Collection**: Handle insurance premium payments

## Key Features

### Parametric Insurance Model

Unlike traditional insurance that requires proof of loss, parametric insurance pays out based on predefined triggers:

- **Wave Height Threshold**: Payout if waves exceed safe operating limits (e.g., 3+ meters)
- **Wind Speed Threshold**: Coverage for dangerous wind conditions (e.g., 25+ knots)
- **Storm Proximity**: Automatic coverage when storms are within specified radius
- **Time-Based**: Protection for registered trip duration

### Microinsurance Focus

Designed specifically for small-scale operations:

- **Affordable Premiums**: Small, manageable premium amounts
- **Flexible Coverage**: Daily or per-trip insurance options
- **Minimal Barriers**: Simple registration process
- **Instant Settlement**: No waiting periods for claim processing

### Blockchain Benefits

- **Trustless Execution**: Code-based guarantees eliminate counterparty risk
- **Transparency**: All stakeholders can verify policies and triggers
- **Immutability**: Policy terms cannot be changed after creation
- **Efficiency**: Reduced overhead compared to traditional insurance administration

## Use Cases

### Daily Fishing Operations

A fisherman purchases daily coverage before heading out. If a storm develops during the trip, the system:

1. Detects dangerous conditions from satellite data
2. Automatically validates the trip registration
3. Confirms parametric thresholds are exceeded
4. Triggers immediate payout to the fisherman's wallet

### Seasonal Coverage

Small fishing cooperatives purchase seasonal policies:

1. Multiple boats covered under group policy
2. Each trip registered with departure/return times
3. Automatic payouts for any trip affected by adverse conditions
4. Reduced administrative overhead for the cooperative

### Storm Protection

Pre-emptive coverage before known storm seasons:

1. Purchase extended coverage during monsoon or hurricane periods
2. System monitors approaching storm systems
3. Automatic payouts if forced to remain in port
4. Financial security during high-risk periods

## Technical Requirements

- **Stacks Blockchain**: Smart contracts deployed on Stacks network
- **Clarity Language**: Contracts written in Clarity for security and predictability
- **Oracle Integration**: External data feed for sea-state conditions
- **Wallet Integration**: User wallets for premium payments and payout receipt

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing
- Node.js and npm (for testing framework)

### Installation

```bash
# Clone the repository
git clone https://github.com/aminaabubakar9097-creator/Decentralized-Fisheries-Insurance.git

# Navigate to project directory
cd Decentralized-Fisheries-Insurance

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
```

## Contract Interaction

### For Fishermen

1. **Purchase Policy**: Call policy creation function with desired coverage parameters
2. **Register Trip**: Register departure with location and expected return time
3. **Receive Payouts**: Automatic transfer if conditions trigger payout

### For Oracle Operators

1. **Submit Data**: Update sea-state conditions at regular intervals
2. **Maintain Accuracy**: Ensure data quality and timeliness
3. **Monitor System**: Track oracle performance and uptime

## Security Considerations

- **Oracle Trust**: System relies on accurate, timely data from trusted oracle sources
- **Premium Reserves**: Adequate reserves must be maintained for potential payouts
- **Parameter Tuning**: Thresholds must balance protection with financial sustainability
- **Access Control**: Administrative functions restricted to authorized addresses

## Future Enhancements

- **Multi-Oracle Integration**: Combine data from multiple sources for redundancy
- **Dynamic Pricing**: Adjust premiums based on seasonal risk profiles
- **Extended Coverage**: Include equipment damage, catch loss, and other perils
- **Mobile Interface**: User-friendly mobile app for fishermen
- **Cooperative DAO**: Decentralized governance for policy parameter adjustment

## Contributing

Contributions are welcome! Please submit pull requests or open issues for bugs and feature requests.

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

This project aims to provide financial protection for small-scale fishing communities who face significant weather-related risks. By combining blockchain technology with satellite data, we can deliver affordable, transparent, and automated insurance coverage to underserved populations.
