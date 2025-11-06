# CrypticVault Smart Contract

## Decrypt Sequences and Unlock Blockchain Treasures

CrypticVault is a decentralized cryptographic challenge platform where chamber architects construct encrypted puzzles, cipher masters decode mysterious sequences, and successful crackers unlock precious STX bounties.

##  Overview

In CrypticVault, chamber architects create secret vaults with encryption sequences. Cipher decoders pay cipher energy to attempt chambers by submitting key sequences. When unlock time arrives, keys are verified against the master solution, and successful crackers release their share of the bounty reserve.

##  Core Features

### For Chamber Architects
- **Construct Chambers**: Create encrypted vaults with mysterious sequences and hidden keys
- **Set Lock Duration**: Define the unlock window for key submissions
- **Automated Locking**: Chambers automatically lock when unlock time expires

### For Cipher Decoders
- **Attempt Decodes**: Submit your key sequence to active chambers
- **Build Crack Sequences**: Track consecutive successful decryptions
- **Unlock Bounties**: Successful crackers release their share from the bounty reserve

### Decryption Metrics
- Chambers attempted and cracked
- Total bounty unlocked
- Current crack sequence and elite sequence achieved
- Master status across the vault network

##  Key Functions

### Chamber Management
- `construct-secret-chamber` - Create a new encrypted challenge
- `attempt-chamber-decode` - Submit your key to an active chamber
- `lock-secret-chamber` - Close submissions when unlock time expires
- `verify-decoder-key` - Verify if a decoder's key matches the master
- `unlock-chamber-bounty` - Successful crackers collect their rewards

### Supreme Keeper Powers
- `set-vault-cipher-cost` - Adjust the cipher energy required to participate
- `emergency-lock-chamber` - Manually lock and open a chamber
- `withdraw-vault-treasury` - Access accumulated vault treasury

##  Economics

- **Cipher Cost**: 1 STX per chamber attempt (configurable)
- **Bounty Distribution**: 50% of the reserve divided among successful crackers
- **Vault Treasury**: Accumulates cipher energy from all decoders

##  Read-Only Functions

Monitor chamber status and statistics:
- `get-secret-chamber` - View chamber details
- `get-chamber-manifest` - Public chamber information
- `get-decoder-key` - Check a decoder's submission
- `get-cipher-decoder` - View decoder statistics
- `is-chamber-active` - Check if a chamber accepts keys
- `can-unlock-bounty` - Verify eligibility to claim rewards

##  Getting Started

1. **Construct Chamber**: Call `construct-secret-chamber` with your sequence and key
2. **Decoders Join**: Participants call `attempt-chamber-decode` with their keys
3. **Lock & Verify**: After lock duration, lock chamber and verify keys
4. **Unlock Rewards**: Successful crackers call `unlock-chamber-bounty`

##  Security Features

- Automatic validation of chamber timing
- Prevention of duplicate decode attempts
- Secure bounty distribution logic
- Emergency keeper controls for edge cases

##  Chamber Lifecycle

```
CONSTRUCTED → ACTIVE → LOCKED → OPENED → BOUNTIES UNLOCKED
```

Each phase ensures fair participation and reward distribution across the encrypted network.

---

**Decode the cipher. Crack the vault. Unlock the bounty.**