# XERC20 OFT Adapter Usage Guide

## Overview

`XERC20MintBurnOFTAdapter` is a direct integration adapter that uses XERC20 tokens without needing a wrapper contract.

## Architecture

```
┌─────────────────────────────────────┐
│  XERC20MintBurnOFTAdapter           │
│  (directly calls XERC20)            │
│                                     │
│  - _debit() → xerc20.burn()        │
│  - _credit() → xerc20.mint()       │
└─────────────────────────────────────┘
              ↓
┌─────────────────────────────────────┐
│  XERC20 Token                       │
│  (with bridge limits)               │
└─────────────────────────────────────┘
```

**Key point**: The adapter **IS** the bridge from XERC20's perspective.

## Deployment

### Simple Deployment

```solidity
// 1. Deploy the adapter
XERC20MintBurnOFTAdapter adapter = new XERC20MintBurnOFTAdapter(
    xerc20Address,
    lzEndpointAddress,
    delegateAddress
);

// 2. Set XERC20 limits for the adapter
IXERC20(xerc20Address).setLimits(
    address(adapter),
    1_000_000 ether,  // mint limit
    1_000_000 ether   // burn limit
);

// Done! Ready to use.
```

### Using Forge Script

```bash
# Set environment variables
export XERC20_ADDRESS=0x...
export LZ_ENDPOINT=0x...
export DELEGATE_ADDRESS=0x...
export MINT_LIMIT=1000000000000000000000000  # optional
export BURN_LIMIT=1000000000000000000000000  # optional

# Deploy
forge script deploy/DeployXERC20Adapter.s.sol:DeployXERC20Adapter \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify
```

## Comparison with Wrapper Approach

### Old Approach (with wrapper)
```
User → OFT Adapter → MintableBurnableXERC20 Wrapper → XERC20
       (3 contracts, circular dependency, complex deployment)
```

### New Approach (direct)
```
User → XERC20MintBurnOFTAdapter → XERC20
       (2 contracts, simple deployment, one transaction)
```

## Benefits

✅ **Simpler**: No wrapper contract needed
✅ **Cleaner**: Direct XERC20 integration
✅ **Gas efficient**: One less contract in the call chain
✅ **Easy deployment**: Single contract, single transaction
✅ **No circular dependency**: Standard deployment flow

## Important Notes

1. **Set limits**: You MUST call `IXERC20.setLimits()` for the adapter address
2. **msg.sender**: Inside XERC20, `msg.sender` will be the adapter address
3. **Limits apply**: XERC20 will check that the adapter has sufficient mint/burn limits
4. **One adapter per chain**: Deploy one adapter per chain in your cross-chain mesh

## Example: Cross-Chain Setup

```solidity
// Chain A (Ethereum)
XERC20MintBurnOFTAdapter adapterA = new XERC20MintBurnOFTAdapter(
    xerc20_eth,
    lzEndpoint_eth,
    delegate
);
IXERC20(xerc20_eth).setLimits(address(adapterA), maxLimit, maxLimit);

// Chain B (Arbitrum)
XERC20MintBurnOFTAdapter adapterB = new XERC20MintBurnOFTAdapter(
    xerc20_arb,
    lzEndpoint_arb,
    delegate
);
IXERC20(xerc20_arb).setLimits(address(adapterB), maxLimit, maxLimit);

// Configure LayerZero peers
adapterA.setPeer(arbChainId, addressToBytes32(address(adapterB)));
adapterB.setPeer(ethChainId, addressToBytes32(address(adapterA)));

// Now users can bridge between chains!
```

## Testing

Check the current limits:

```solidity
uint256 mintLimit = IXERC20(xerc20).mintingMaxLimitOf(address(adapter));
uint256 burnLimit = IXERC20(xerc20).burningMaxLimitOf(address(adapter));
uint256 currentMintLimit = IXERC20(xerc20).mintingCurrentLimitOf(address(adapter));
uint256 currentBurnLimit = IXERC20(xerc20).burningCurrentLimitOf(address(adapter));
```

## Troubleshooting

**Error: `IXERC20_NotHighEnoughLimits`**
- The adapter doesn't have sufficient limits on the XERC20 token
- Call `IXERC20.setLimits()` to increase the limits

**Error: Adapter can't call burn/mint**
- Ensure you called `setLimits()` for the adapter address (not the wrapper!)
- Check that the limits haven't been exhausted
