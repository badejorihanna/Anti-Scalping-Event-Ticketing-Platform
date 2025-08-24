# Anti-Scalping Event Ticketing Platform

A comprehensive blockchain-based ticketing system built on Stacks using Clarity smart contracts. This platform eliminates ticket scalping and fraud through unique identification, transfer restrictions, dynamic pricing, and fan verification.

## System Architecture

### Core Contracts

1. **ticket-core.clar** - Main ticket NFT contract with unique identification
2. **event-manager.clar** - Event creation and management system
3. **user-verification.clar** - Fan identity verification and loyalty programs
4. **pricing-engine.clar** - Dynamic pricing and revenue sharing logic
5. **transfer-control.clar** - Anti-scalping transfer restrictions and authorized resales

### Key Features

#### Anti-Scalping Measures
- **Unique Ticket Authentication**: Each ticket is a unique NFT with cryptographic verification
- **Transfer Restrictions**: Tickets can only be transferred through authorized channels
- **Identity Verification**: Users must verify their identity to purchase tickets
- **Resale Controls**: Authorized resale marketplace with price caps and seller verification

#### Dynamic Pricing System
- **Demand-Based Pricing**: Ticket prices adjust based on real-time demand
- **Availability Scaling**: Prices increase as tickets become scarce
- **Fan Loyalty Discounts**: Verified fans receive pricing benefits
- **Revenue Optimization**: Automatic revenue distribution to stakeholders

#### Fan Verification & Loyalty
- **Identity Verification**: KYC-style verification for ticket purchasers
- **Loyalty Points System**: Reward frequent attendees with benefits
- **Purchase History**: Track fan engagement across events
- **Priority Access**: Verified fans get early access to popular events

#### Revenue Sharing
- **Multi-Party Distribution**: Automatic splits between venues, artists, and promoters
- **Transparent Accounting**: All revenue flows recorded on-chain
- **Configurable Splits**: Event organizers can set custom revenue percentages
- **Real-Time Payouts**: Instant distribution upon ticket sales

## Contract Interactions

\`\`\`
Event Creation Flow:
1. Event organizer calls event-manager to create event
2. Pricing engine sets initial ticket prices
3. User verification system opens registration
4. Tickets are minted through ticket-core contract

Purchase Flow:
1. User completes verification through user-verification
2. Pricing engine calculates current ticket price
3. Payment processed and revenue distributed
4. Unique ticket NFT minted to user's wallet

Transfer/Resale Flow:
1. Transfer-control validates transfer eligibility
2. If resale, pricing engine enforces price caps
3. User verification confirms buyer identity
4. Ticket ownership transferred on-chain
   \`\`\`

## Technical Implementation

### Data Structures

- **Tickets**: NFT-based with metadata including event ID, seat info, and verification hash
- **Events**: Comprehensive event data with capacity, pricing rules, and revenue splits
- **Users**: Verified user profiles with loyalty status and purchase history
- **Transfers**: Complete audit trail of all ticket movements

### Security Features

- **Cryptographic Verification**: Each ticket has unique hash preventing counterfeiting
- **Multi-Signature Controls**: Critical operations require multiple approvals
- **Time-Locked Transfers**: Prevent rapid resale speculation
- **Whitelist Management**: Authorized resellers and transfer recipients

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js 18+ for testing
- Stacks wallet for contract deployment

### Installation

\`\`\`bash
npm install
clarinet check
clarinet test
\`\`\`

### Testing

\`\`\`bash
npm test
\`\`\`

### Deployment

\`\`\`bash
clarinet deploy --testnet
\`\`\`

## Contract Addresses

*To be updated after deployment*

## Contributing

Please read our contribution guidelines and ensure all tests pass before submitting pull requests.

## License

MIT License - see LICENSE file for details.
