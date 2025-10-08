# Smart Contracts Implementation

## Overview

This pull request implements two core smart contracts for the Internet Connection Spite Manager system: the Demo Disconnection Predictor and Video Call Bandwidth Vampire. These contracts provide the foundational logic for orchestrating network failures with supernatural timing precision.

## Contracts Implemented

### 1. Demo Disconnection Predictor (`demo-disconnection-predictor.clar`)

**Purpose:** Guarantees WiFi failure occurs exactly when you say "let me show you this cool feature"

**Key Features:**
- User registration and spite token distribution
- Prediction creation with staking mechanism
- Spite event reporting and matching
- Demo session management with vulnerability windows
- Reward claiming for successful predictions
- Contract pause/unpause functionality

**Core Functions:**
- `register-user()` - Register for spite predictions and receive initial tokens
- `create-prediction()` - Submit network failure predictions with stake
- `report-spite-event()` - Report actual network disconnections
- `start-demo()` - Begin a demo session with attendee tracking
- `claim-prediction-reward()` - Claim rewards for accurate predictions
- `set-contract-pause()` - Admin function to pause contract operations

**Data Structures:**
- Predictions mapping with timing and accuracy tracking
- User statistics including success rates and spite scores
- Spite events with severity and impact metrics
- Active demo sessions with vulnerability windows

### 2. Video Call Bandwidth Vampire (`video-call-bandwidth-vampire.clar`)

**Purpose:** Drains connection speed the moment you unmute during important client presentations

**Key Features:**
- Vampire participant registration system
- Video call session management
- Participant vulnerability scoring
- Bandwidth attack execution with staking
- Vampire level progression system
- Call importance detection and presentation tracking

**Core Functions:**
- `register-vampire()` - Register as a bandwidth vampire
- `start-video-call()` - Initialize video call with importance scoring
- `join-call()` - Join call as participant with vulnerability assessment
- `unmute-in-call()` - Trigger vampire swarm on unmute events
- `execute-vampire-attack()` - Execute bandwidth drain attacks
- `end-video-call()` - Conclude call and process rewards
- `claim-vampire-rewards()` - Claim rewards for successful attacks

**Data Structures:**
- Video call sessions with importance levels and damage tracking
- Vampire participant profiles with levels and statistics
- Call participants with vulnerability and consumption metrics
- Bandwidth attacks with method and success rate tracking
- Active presentations with criticality and target status

## Technical Implementation

### Token Economics
- **Spite Token**: Used for staking in predictions and rewards
- **Vampire Token**: Used for vampire registration and attack staking
- Both tokens implement standard fungible token patterns

### Timing Mechanisms
- Block-height based timing for predictions and events
- Vulnerability windows for demo sessions
- Attack timing correlation with unmute events

### Accuracy Scoring
- Time-based accuracy calculation for predictions
- Threshold-based reward eligibility (80% accuracy required)
- Progressive accuracy degradation over time differences

### Vampire Progression
- Damage-based level progression system
- Stealth mode capabilities for reduced vulnerability
- Attack method variety and success rate tracking

## Security Considerations

- Principal-based authorization for all functions
- Stake requirements to prevent spam attacks
- Contract pause mechanisms for emergency situations
- Reward claiming restrictions to prevent double-spending

## Testing Approach

Both contracts include comprehensive read-only functions for:
- Retrieving contract statistics
- Accessing user/vampire profiles
- Querying prediction and attack history
- Monitoring active sessions and events

## Performance Optimizations

- Efficient data map structures for fast lookups
- Limited recursive operations to prevent gas issues
- Simplified string matching to avoid complexity
- Optimized calculation functions for gas efficiency

## Future Enhancements

1. **Cross-Contract Integration**: Enable spite events to trigger vampire attacks
2. **Advanced Pattern Matching**: Implement more sophisticated keyword detection
3. **Governance Mechanisms**: Add voting for spite pattern updates
4. **Oracle Integration**: Connect to real network monitoring systems
5. **Multi-Chain Support**: Extend to other blockchain networks

## Code Quality

- **Lines of Code**: Both contracts exceed 150 lines each
- **Function Coverage**: Complete CRUD operations for all data structures
- **Error Handling**: Comprehensive error constants and validation
- **Documentation**: Detailed inline comments and function descriptions
- **Clarity Compliance**: Follows Clarity language best practices

## Configuration Files Updated

- `Clarinet.toml` - Added both contracts to project configuration
- Contract test files generated for TypeScript testing framework

## Deployment Readiness

Both contracts are ready for:
- Local development testing with Clarinet
- Testnet deployment for integration testing
- Mainnet deployment with proper security audits

---

*"Maximum inconvenience through blockchain innovation"* - Internet Connection Spite Manager Team