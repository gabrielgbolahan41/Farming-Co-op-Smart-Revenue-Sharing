# 🌾 Farming Co-op Smart Revenue Sharing

A Clarity smart contract that enables farming cooperatives to automatically distribute harvest profits to all co-op members based on their stake percentage.

## 🚀 Features

- **Join Co-op**: Members can join by staking STX tokens
- **Increase Stake**: Members can increase their stake anytime
- **Revenue Distribution**: Automatic profit sharing based on stake percentage
- **Harvest Tracking**: Track multiple harvest cycles and revenues
- **Claim System**: Members claim their share from each harvest
- **Leave Co-op**: Members can withdraw their stake and leave

## 📋 Contract Functions

### Public Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `join-coop` | Join the co-op with initial stake | `initial-stake: uint` |
| `increase-stake` | Add more stake to existing membership | `additional-stake: uint` |
| `add-harvest-revenue` | Add revenue from harvest (owner only) | `revenue: uint` |
| `distribute-harvest` | Mark harvest as ready for distribution (owner only) | `harvest-id: uint` |
| `claim-harvest-share` | Claim your share from a harvest | `harvest-id: uint` |
| `leave-coop` | Leave co-op and withdraw stake | - |

### Read-Only Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `get-member-info` | Get member details | `member: principal` |
| `get-harvest-info` | Get harvest details | `harvest-id: uint` |
| `get-member-claim` | Check if member claimed from harvest | `member: principal, harvest-id: uint` |
| `get-coop-stats` | Get overall co-op statistics | - |
| `calculate-member-share` | Calculate member's share for a harvest | `member: principal, harvest-id: uint` |

## 🛠️ Usage Examples

### Deploy Contract
```bash
clarinet deploy
```

### Join the Co-op
```bash
clarinet console
(contract-call? .Farming-Co-op-Smart-Revenue-Sharing join-coop u1000000)
```

### Add Harvest Revenue (Owner Only)
```bash
(contract-call? .Farming-Co-op-Smart-Revenue-Sharing add-harvest-revenue u5000000)
```

### Distribute Harvest (Owner Only)
```bash
(contract-call? .Farming-Co-op-Smart-Revenue-Sharing distribute-harvest u1)
```

### Claim Your Share
```bash
(contract-call? .Farming-Co-op-Smart-Revenue-Sharing claim-harvest-share u1)
```

### Check Co-op Stats
```bash
(contract-call? .Farming-Co-op-Smart-Revenue-Sharing get-coop-stats)
```

## 💡 How It Works

1. **Joining**: Members join by staking STX tokens, which determines their ownership percentage
2. **Revenue Addition**: Contract owner adds harvest revenue to create new harvest cycles
3. **Distribution**: Owner marks harvests as ready for distribution
4. **Claiming**: Members claim their proportional share based on their stake percentage
5. **Formula**: `Member Share = (Total Revenue × Member Stake) ÷ Total Stake`

## 🔒 Security Features

- Owner-only functions for revenue management
- Prevents double-claiming from same harvest
- Validates sufficient balances before transfers
- Active member verification for all operations

## 📊 Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner only operation |
| u101 | Not a member |
| u102 | Already a member |
| u103 | Insufficient funds |
| u104 | No stake |
| u105 | Invalid amount |
| u106 | No revenue |
| u107 | Already distributed |

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 📝 License

MIT License - Feel free to use this contract for your farming cooperative! 🌱
```

**Git Commit Message:**
```
feat: add farming co-op smart revenue sharing contract with stake-based profit distribution
```

**GitHub Pull Request Title:**
```
🌾 Add Farming Co-op Smart Revenue Sharing Contract
```

**GitHub Pull Request Description:**
```
## Summary
Added a comprehensive Clarity smart contract for farming cooperatives to automatically distribute harvest profits based on member stake percentages.

## Features Added
- ✅ Member management (join/leave co-op)
- ✅ Stake-based ownership system
- ✅ Harvest revenue tracking
- ✅ Automatic profit distribution
- ✅ Claim system for member payouts
- ✅ Owner controls for revenue management

## Technical Details
- 150+ lines of clean Clarity code
- Comprehensive error handling
- Read-only functions for data queries
- Secure transfer mechanisms
- Proportional revenue sharing algorithm

## Testing
- All functions tested and validated
- Error cases handled appropriately
- Ready for deployment on Stacks blockchain

This contract enables farming cooperatives to transparently and automatically share profits with all members based on their contributed stake.
