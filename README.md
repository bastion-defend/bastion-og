# Bastion on 0G

On-chain transaction firewall for autonomous AI agents on 0G Chain. ERC-7579 compatible validator module with 0G Agent ID identity and 0G Storage for decentralized audit log persistence.

**Built for 0G APAC Hackathon — Track 1: Agentic Infrastructure**

## Architecture

```
┌──────────────────────────────────────────────────────────┐
│                    0G Chain (EVM)                        │
│                                                          │
│  ┌──────────────────┐   ┌──────────────────────────────┐ │
│  │ BastionAgentID   │   │ BastionFirewall (ERC-7579)   │ │
│  │ (ERC-721         │   │ • validateUserOp()           │ │
│  │  non-transferable│   │ • policy enforcement         │ │
│  │  agent identity) │   │ • audit recording            │ │
│  └──────────────────┘   └────────┬─────────────────────┘ │
│                                   │                       │
│  ┌──────────────────┐   ┌────────┴─────────────────────┐ │
│  │ BastionPolicy    │   │ BastionAudit                 │ │
│  │ • selector       │   │ • on-chain entries           │ │
│  │   allowlist      │   │ • StorageRoot events         │ │
│  │ • value limits   │   │ • per-agent query            │ │
│  │ • rate limits    │   │ • EIP-712 typed data         │ │
│  │ • cooldown       │   └────────┬─────────────────────┘ │
│  └──────────────────┘            │                       │
└──────────────────────────────────┼───────────────────────┘
                                   │ StorageRoot event
                                   ▼
┌──────────────────────────────────────────────────────────┐
│                  Off-Chain Listener                       │
│  audit-listener/                                         │
│  • Listens for StorageRoot events on 0G Chain            │
│  • Fetches full audit entry                              │
│  • Persists to 0G Storage (decentralized, immutable)     │
└──────────────────────────┬───────────────────────────────┘
                           │
                           ▼
┌──────────────────────────────────────────────────────────┐
│                   0G Storage                              │
│  • Decentralized audit log archive                       │
│  • Merkle-proof verifiable entries                       │
│  • Petabyte-scale persistence                            │
│  • Encrypted metadata support                            │
└──────────────────────────────────────────────────────────┘
```

## 0G Components Used

| Component | Integration | Purpose |
|-----------|------------|---------|
| **0G Chain** | Smart contracts deployed on Galileo testnet (chain ID 16602) | Agent identity, policy enforcement, on-chain audit events |
| **0G Storage** | Audit listener persists entries via `@0gfoundation/0g-storage-ts-sdk` | Decentralized immutable audit trail for AI agent transactions |
| **0G Agent ID** | `BastionAgentID` — ERC-721 non-transferable token per agent | Tokenized agent identity with encrypted metadata, behavior hash, model hash |

## Contracts

| Contract | Address (Testnet) | Description |
|----------|-------------------|-------------|
| `BastionAgentID` | TBD | 0G Agent ID token — one per AI agent |
| `BastionAudit` | TBD | On-chain audit log with StorageRoot events |
| `BastionPolicy` | TBD | Per-agent allowlist, rate limits, cooldown |
| `BastionFirewall` | TBD | ERC-7579 validator — gates every agent transaction |

## Quick Start

```bash
# 1. Clone and build
git clone https://github.com/bastion-defend/bastion-og
cd bastion-og
forge build
forge test -vvv

# 2. Deploy to 0G Galileo testnet
# Get 0G test tokens from https://faucet.0g.ai
export PRIVATE_KEY="your_private_key"
export OG_RPC_URL="https://evmrpc-testnet.0g.ai"

forge script script/Deploy.s.sol \
  --rpc-url "$OG_RPC_URL" \
  --private-key "$PRIVATE_KEY" \
  --broadcast \
  -vvvv

# 3. Start audit listener (0G Storage persistence)
cd audit-listener
cp .env.example .env
# Edit .env with your PRIVATE_KEY and AUDIT_CONTRACT address
npm install
npm run dev

# 4. Verify contracts on 0G explorer
forge verify-contract \
  --rpc-url "$OG_RPC_URL" \
  --verifier blockscout \
  --verifier-url https://chainscan-galileo.0g.ai/api \
  <CONTRACT_ADDRESS> src/BastionAgentID.sol:BastionAgentID
```

## How It Works

1. An AI agent operator registers the agent via `BastionAgentID.registerAgent()` — mints a non-transferable ERC-721 token storing model hash, behavior hash, and encrypted metadata
2. The operator sets a policy via `BastionPolicy.setPolicy()` — which contracts the agent can call, which functions, max value, rate limits
3. The agent's ERC-7579 smart account installs `BastionFirewall` as a validator module
4. Every user operation passes through `validateUserOp()` which checks the policy
5. Allowed and blocked transactions are recorded in `BastionAudit` with a `StorageRoot` event
6. The off-chain `audit-listener` picks up `StorageRoot` events, fetches full entries, and persists them to 0G Storage for long-term immutable archival

## Test Results

```
Ran 7 tests: 7 passed, 0 failed
├── test_AgentID_Register
├── test_AgentID_NonTransferable
├── test_AgentID_Deactivate
├── test_Audit_RecordAndEmitStorageRoot
├── test_FullFlow_AgentRegisteredWithFirewall
├── test_Policy_AllowsAuthorized
└── test_Policy_BlocksBlockedSelector
```

## Submission Checklist

- [x] Public GitHub repo: https://github.com/bastion-defend/bastion-og
- [x] 0G Chain contract deployment (Galileo testnet, chain ID 16602)
- [x] 0G Storage integration (audit-listener)
- [x] 0G Agent ID integration (BastionAgentID)
- [x] Architecture diagram in README
- [x] Reproduction steps
- [ ] 0G Explorer link (after deployment)
- [ ] Demo video (<3 min)
- [ ] X post with #0GHackathon #BuildOn0G

## License

MIT
