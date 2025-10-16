
A decentralized autonomous organization (DAO) for peer-authored educational content built on Stacks blockchain using Clarity smart contracts.

## 🌟 Overview

TextDAO revolutionizes educational content creation by enabling peer-to-peer authoring of textbooks through blockchain technology. Authors collaborate on textbooks, earn governance tokens for contributions, and participate in democratic decision-making about content quality and direction.

## 🎯 Key Features

### Core Functionality
- **Textbook Registry**: Create, manage, and track educational textbooks
- **Author Collaboration**: Multiple authors can contribute to single textbooks
- **Token-Based Governance**: Earn TEXT tokens for contributions and participation
- **Content Quality Control**: Community-driven quality assurance through voting
- **Contribution Tracking**: Transparent record of all author contributions
- **Revenue Sharing**: Fair distribution of rewards based on contribution levels

### Smart Contracts

#### 1. Textbook Registry Contract (`textbook-registry.clar`)
- Manages textbook creation and metadata
- Tracks author contributions and collaboration
- Implements content versioning system
- Handles textbook status and quality ratings
- Manages contributor permissions and roles

#### 2. Governance Token Contract (`governance-token.clar`)
- TEXT token implementation for DAO governance
- Reward distribution for authors and contributors
- Voting power allocation based on token holdings
- Token minting for quality contributions
- Staking mechanisms for long-term alignment

## 🏗️ System Architecture

```
TextDAO Ecosystem
├── Textbook Registry
│   ├── Book Creation & Management
│   ├── Author Collaboration
│   ├── Content Versioning
│   └── Quality Control
└── Governance Token
    ├── TOKEN Distribution
    ├── Voting Rights
    ├── Reward System
    └── Staking Mechanisms
```

## 🔧 Technical Implementation

### Data Structures

#### Textbooks
- **ID**: Unique identifier for each textbook
- **Title**: Educational content title
- **Subject**: Academic subject category
- **Authors**: List of contributing authors
- **Status**: Current state (draft, published, archived)
- **Quality Score**: Community-driven quality rating
- **Creation Date**: Timestamp of initial creation
- **Last Updated**: Most recent modification timestamp

#### Authors
- **Principal**: Stacks address of the author
- **Contribution Score**: Cumulative contribution points
- **Total Earnings**: TEXT tokens earned from contributions
- **Active Books**: Number of textbooks currently contributing to
- **Reputation**: Community-assessed author reputation

#### Contributions
- **Textbook ID**: Reference to the textbook
- **Author**: Contributing author's principal
- **Contribution Type**: Type of contribution (writing, editing, review)
- **Timestamp**: When the contribution was made
- **Reward Amount**: TEXT tokens earned for the contribution

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks Wallet for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd TextDAO
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## 📋 Usage Examples

### Creating a New Textbook
```clarity
(contract-call? .textbook-registry create-textbook 
  "Advanced Calculus" 
  "Mathematics" 
  "Comprehensive guide to advanced calculus concepts")
```

### Contributing to a Textbook
```clarity
(contract-call? .textbook-registry add-contribution 
  u1 
  "writing" 
  "Added chapter on differential equations")
```

### Earning Governance Tokens
```clarity
(contract-call? .governance-token mint-reward 
  tx-sender 
  u100)
```

## 🎭 User Roles

### Authors
- Create new textbooks
- Contribute content to existing textbooks
- Earn TEXT tokens for contributions
- Participate in governance decisions

### Reviewers
- Assess content quality
- Vote on textbook improvements
- Earn tokens for quality reviews
- Help maintain educational standards

### Token Holders
- Vote on governance proposals
- Stake tokens for additional rewards
- Participate in protocol upgrades
- Influence platform direction

## 🏆 Tokenomics

### TEXT Token Distribution
- **Author Rewards**: 60% of tokens for content creation
- **Review Rewards**: 20% for quality assurance
- **DAO Treasury**: 15% for governance and development
- **Initial Team**: 5% for platform development

### Reward Mechanisms
- **Per Contribution**: Base reward for each valid contribution
- **Quality Bonus**: Additional rewards for high-quality content
- **Collaboration Bonus**: Extra tokens for multi-author projects
- **Long-term Incentives**: Staking rewards for token holders

## 🔒 Security Features

- **Access Control**: Role-based permissions for different functions
- **Input Validation**: Comprehensive validation of all user inputs
- **Error Handling**: Proper error responses for edge cases
- **Overflow Protection**: Safe arithmetic operations
- **State Consistency**: Atomic operations to maintain data integrity

## 🧪 Testing

The project includes comprehensive test suites for both contracts:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/textbook-registry_test.ts
```

## 📚 API Reference

### Textbook Registry Functions
- `create-textbook`: Initialize new educational content
- `add-contribution`: Record author contributions
- `update-quality-score`: Modify textbook quality ratings
- `get-textbook-info`: Retrieve textbook metadata
- `get-author-stats`: View author contribution statistics

### Governance Token Functions
- `mint-reward`: Create tokens for contributions
- `transfer-tokens`: Send tokens between users
- `get-balance`: Check token balance
- `stake-tokens`: Lock tokens for governance rights
- `vote-proposal`: Participate in DAO decisions

## 🤝 Contributing

We welcome contributions from the community! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write comprehensive tests
4. Ensure `clarinet check` passes
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://docs.hiro.so/clarinet/)

## 📞 Support

For support and questions:
- Create an issue on GitHub
- Join our Discord community
- Follow us on Twitter

---

Built with ❤️ on Stacks blockchain using Clarity smart contracts.