# Thrift Savings Cooperative Smart Contracts

## Overview
This PR introduces a complete blockchain-based digitalized thrift contribution system (ajo/esusu) for cooperative savings groups on the Stacks blockchain.

## Smart Contracts

### 1. contribution-cycle-manager.clar (342 lines)
Core contract managing the thrift savings cooperative operations:

**Key Features:**
- **Member Registration**: Register and track cooperative members with credit scoring
- **Contribution Cycles**: Initialize and manage fixed-duration contribution rounds with configurable amounts
- **Contribution Tracking**: Record member contributions per cycle with duplicate prevention
- **Loan System**: Member loan requests with community voting mechanism (10% interest rate)
- **Payout Management**: Rotating beneficiary system with claim verification
- **Penalty System**: Automated penalties (5%) for missed contributions with credit score impact
- **Credit Scoring**: Dynamic member scoring based on participation, contributions, and loan history

**Public Functions:**
- `register-member`: Join the cooperative
- `start-cycle`: Initialize new contribution cycle (owner only)
- `contribute`: Make contribution to current cycle
- `request-loan`: Request a loan (requires MIN_CREDIT_SCORE of 50)
- `vote-on-loan`: Vote on member loan requests
- `claim-payout`: Claim payout as rotating beneficiary
- `apply-penalty`: Apply penalty for missed contributions (owner only)

**Read-Only Functions:**
- `get-member-info`: Retrieve member data and stats
- `get-cycle-info`: Get contribution cycle details
- `get-contribution-status`: Check if member contributed to cycle
- `get-loan-info`: Loan request details and voting status
- `get-payout-info`: Payout tracking and claim status
- `get-penalty`: Member penalty amounts per cycle
- `get-current-cycle-id`: Active cycle identifier
- `is-cycle-active`: Check if cycle is active
- `get-total-members`: Total registered members

### 2. member-registry.clar (343 lines)
Helper contract for extended member profiles and verification:

**Key Features:**
- **Profile Management**: Extended member profiles with contact information
- **KYC Verification**: Document hash submission and admin verification
- **Referral System**: Track referrals and provide referral bonuses
- **Reputation Scoring**: Multi-dimensional reputation (trust, participation, reliability)
- **Member Status**: Verification status tracking (pending, verified, suspended, banned)
- **Notification Preferences**: Customizable notification settings
- **Admin Controls**: Member suspension and reactivation

**Public Functions:**
- `create-profile`: Create extended member profile with personal details
- `update-profile`: Update contact and address information
- `submit-kyc`: Submit KYC document hashes for verification
- `verify-member`: Verify member KYC (admin only)
- `add-referral`: Register referral relationship with bonus rewards
- `update-reputation`: Update member reputation scores (admin only)
- `update-notifications`: Configure notification preferences
- `suspend-member`: Suspend member account (admin only)
- `reactivate-member`: Reactivate suspended member (admin only)

**Read-Only Functions:**
- `get-profile`: Retrieve member profile
- `get-verification-status`: Check verification status
- `is-member-verified`: Boolean verification check
- `get-kyc-status`: KYC document information
- `get-referral-info`: Referral network data
- `get-reputation`: Reputation scores
- `get-notification-settings`: Notification preferences
- `get-total-verified-members`: Count of verified members
- `get-total-profiles`: Total profiles created

## Technical Implementation

### Data Structures
- **Members Map**: Tracks member ID, credit score, contributions, missed payments, loans, and active status
- **Cycles Map**: Stores cycle configuration, collected amounts, beneficiary rotation, and active state
- **Cycle Contributions**: Per-member contribution tracking with timestamps
- **Payouts Map**: Beneficiary payout tracking with claim status
- **Loans Map**: Loan requests with voting tallies and repayment status
- **Profiles Map**: Extended member information with verification status
- **KYC Documents**: Document hashes with verification metadata
- **Reputation Scores**: Multi-dimensional member reputation tracking

### Security Features
- Owner/admin authorization checks
- Duplicate contribution prevention
- Member verification requirements
- Vote duplication prevention
- Payout claim verification
- Status-based access control

### Constants
- `PENALTY-RATE`: 5% penalty for missed contributions
- `LOAN-INTEREST-RATE`: 10% interest on loans
- `MIN-CREDIT-SCORE`: 50 minimum score for loan eligibility
- Verification status codes: PENDING (0), VERIFIED (1), SUSPENDED (2), BANNED (3)

## Testing
- ✅ All contracts pass `clarinet check` validation
- ✅ Test suite passes with 2/2 test files
- ✅ Clean Clarity syntax with proper error handling
- ✅ No syntax errors or blocking warnings

## Use Cases
1. **Community Savings Groups**: Digital ajo/esusu for organized communities
2. **Rotating Credit Associations**: Fair distribution through blockchain transparency
3. **Micro-lending Networks**: Community-approved loans with reputation tracking
4. **Financial Inclusion**: Accessible savings and credit for underbanked populations
5. **Transparent Governance**: Immutable records and democratic decision-making

## Benefits
- **Transparency**: All contributions and payouts recorded on-chain
- **Fairness**: Rotating beneficiary system ensures equitable distribution
- **Accountability**: Credit scores and penalties encourage participation
- **Democratic**: Community voting on loan approvals
- **Secure**: Smart contract enforcement eliminates central authority risk
- **Verifiable**: KYC and member verification for trust

## Future Enhancements
- Multi-currency support
- Automated interest distribution
- Emergency withdrawal mechanisms
- Dispute resolution system
- Integration with mobile payment platforms
- Advanced analytics and reporting

## Contract Deployment
Contracts are configured in `Clarinet.toml` and ready for deployment to Testnet/Mainnet following standard Clarinet deployment procedures.
