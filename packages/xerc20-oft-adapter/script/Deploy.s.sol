// SPDX-License-Identifier: MIT
pragma solidity ^0.8.22;

import 'forge-std/Script.sol';
import {stdJson} from 'forge-std/StdJson.sol';
import '../src/contracts/XERC20OFTAdapter.sol';
import '../src/contracts/IXERC20.sol';

/**
 * @title Deploy XERC20 OFT Adapter
 * @notice Foundry deployment script for XERC20OFTAdapter
 *
 * Usage:
 * source .env
 * forge script script/Deploy.s.sol:DeployXERC20OFTAdapter \
 *   --rpc-url $RPC_URL \
 *   --broadcast \
 *   --verify \
 *   -vvvv
 */

// NOTE: IMPORTANT! Struct members should be order by ALPHABETICAL order. DO NOT modify them.
// Please read https://book.getfoundry.sh/cheatcodes/parse-json to understand the
// limitations and caveats of the JSON parsing cheats.

struct ChainDetails {
  address delegate;
  address lzEndpoint; // The LayerZero endpoint address of the xERC20
  string rpcEnvName; // The name of the RPC to use from the .env file
  address xErc20;
}

struct DeploymentConfig {
  ChainDetails[] chainDetails;
}

contract DeployXERC20OFTAdapter is Script {
  using stdJson for string;

  uint256 public deployer = vm.envUint('DEPLOYER_PRIVATE_KEY');

  function run() public {
        string memory _json = vm.readFile('./script/deployment-config.json');
        DeploymentConfig memory _data = abi.decode(_json.parseRaw('.'), (DeploymentConfig));
        uint256 _chainAmount = _data.chainDetails.length;

    for (uint256 i; i < _chainAmount; i++) {
      ChainDetails memory _chainDetails = _data.chainDetails[i];

        // Load environment variables
        address xErc20Token = _chainDetails.xErc20;
        address lzEndpoint = _chainDetails.lzEndpoint;
        address delegate = _chainDetails.delegate;

        vm.createSelectFork(vm.rpcUrl(vm.envString(_chainDetails.rpcEnvName)));

        console.log('=== Deploying XERC20 OFT Adapter ===');
        console.log('XERC20 Token:', xErc20Token);
        console.log('LZ Endpoint:', lzEndpoint);
        console.log('Delegate:', delegate);
        console.log('');

        vm.startBroadcast(deployer);

        // Deploy the adapter
        XERC20OFTAdapter adapter = new XERC20OFTAdapter(
            xErc20Token,
            lzEndpoint,
            delegate
        );

        console.log('Adapter deployed at:', address(adapter));
        console.log('');

        console.log('=== Deployment Complete ===');
        console.log('Adapter:', address(adapter));
        console.log('Token:', adapter.token());
        console.log('');
        console.log('Next steps:');
        console.log('1. Set XERC20 limits: IXERC20.setLimits(adapter, mintLimit, burnLimit)');
        console.log('2. Configure LayerZero peers on other chains');
        console.log('3. Call adapter.setPeer(dstEid, peerAddress) for each chain');

        vm.stopBroadcast();
    }
    }
}
