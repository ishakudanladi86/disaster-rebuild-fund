
A blockchain-based crowdfunding platform designed specifically for disaster recovery and rebuilding projects. This smart contract enables transparent fund management, milestone-based progress tracking, and community-driven oversight for reconstruction efforts following natural disasters or catastrophic events.

## Overview

The platform allows disaster relief organizations, community groups, and affected individuals to create rebuilding projects with defined milestones and funding goals. Contributors can donate STX tokens, track project progress, vote on milestone completions, and ensure funds are released only when reconstruction objectives are met.

## Core Features

### Project Creation & Management
- Organizations can register rebuilding projects with detailed information
- Set funding goals and define multiple completion milestones
- Specify project duration and emergency status
- Track project lifecycle from active to completed or cancelled

### Tokenized Contributions
- Contributors receive proportional shares based on donation amounts
- Share-based voting rights for milestone verification
- Transparent tracking of all donations and contributors
- Refund mechanisms for cancelled or failed projects

### Milestone-Based Fund Release
- Projects divided into verifiable reconstruction milestones
- Community voting required to approve milestone completion
- Funds released incrementally as milestones are achieved
- Evidence documentation for each milestone

### Transparent Governance
- Contributors vote on milestone completions
- Dispute resolution mechanisms for contested milestones
- Project owners can request milestone verification
- Emergency pause functionality for critical issues

## Data Structures

### Projects
Each rebuilding project contains:
- Project owner and organization details
- Funding goal and current raised amount
- Project status (active, completed, cancelled)
- Emergency flag for urgent rebuilding needs
- Creation and deadline timestamps
- Total milestone count and completed milestones

### Milestones
Each milestone includes:
- Description of reconstruction objective
- Target completion date
- Funding allocation percentage
- Verification status and evidence
- Community votes for approval
- Release status of allocated funds

### Contributors
Tracking system for:
- Individual contribution amounts
- Share allocation per project
- Voting eligibility and history
- Refund claims for cancelled projects

## Usage

### For Project Owners
1. Create a rebuilding project with funding goal
2. Define reconstruction milestones with specific objectives
3. Submit evidence when milestones are completed
4. Request community verification for fund release
5. Withdraw approved milestone funds

### For Contributors
1. Browse active rebuilding projects
2. Contribute STX to support reconstruction
3. Receive proportional voting shares
4. Vote on milestone completion verification
5. Track project progress and fund usage

### For Community Oversight
1. Review milestone completion evidence
2. Participate in verification voting
3. Monitor fund allocation and usage
4. Report concerns or disputes
5. Support transparent reconstruction efforts

## Security Features

- Milestone verification requires majority vote
- Funds locked until milestone approval
- Refund protection for failed projects
- Emergency pause capability
- Owner withdrawal restrictions
- Time-locked milestone releases

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- No external dependencies or cross-contract calls
- Gas-optimized for large-scale crowdfunding
- Comprehensive error handling

## Project Lifecycle

1. **Creation**: Project registered with goals and milestones
2. **Funding**: Contributors donate and receive shares
3. **Building**: Project owner works on reconstruction
4. **Verification**: Community votes on milestone completion
5. **Release**: Approved funds transferred to project owner
6. **Completion**: All milestones achieved and funds distributed

## Benefits

- **Transparency**: All transactions and votes recorded on blockchain
- **Accountability**: Milestone-based fund release ensures progress
- **Community Trust**: Collective verification prevents fraud
- **Efficiency**: Automated fund management reduces overhead
- **Traceability**: Complete audit trail for disaster relief efforts
- **Accessibility**: Anyone can contribute to rebuilding projects

## License

MIT License
