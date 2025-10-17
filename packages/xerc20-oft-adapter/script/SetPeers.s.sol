// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.22;

import "forge-std/Script.sol";
import {stdJson} from 'forge-std/StdJson.sol';
import { IOAppCore } from "@layerzerolabs/oapp-evm/contracts/oapp/interfaces/IOAppCore.sol";

// NOTE: IMPORTANT! Struct members should be ordered ALPHABETICALLY.
// Please read https://book.getfoundry.sh/cheatcodes/parse-json

struct ChainDetails {
    address oapp;
    uint32[] remoteEIDs;
    address[] remoteOFTAddresses;
    string rpcEnvName;
}

struct PeersConfig {
    ChainDetails[] chainDetails;
}

/// @title LayerZero Set Peers Script
/// @notice Configures peer relationships between OApps on different chains
/// @dev This script sets up bidirectional peer connections for cross-chain messaging
contract SetPeers is Script {
    using stdJson for string;

    uint256 public deployer = vm.envUint('DEPLOYER_PRIVATE_KEY');

    function run() external {
        string memory _json = vm.readFile('./script/set-peers.json');
        PeersConfig memory _data = abi.decode(_json.parseRaw('.'), (PeersConfig));
        uint256 _chainAmount = _data.chainDetails.length;

        // For each chain, set its remote peers
        for (uint256 i; i < _chainAmount; i++) {
            ChainDetails memory localChain = _data.chainDetails[i];

            console.log('');
            console.log('=== Setting Peers for Chain ===');
            console.log('Chain RPC:', localChain.rpcEnvName);
            console.log('Local OApp:', localChain.oapp);
            console.log('');

            // Validate arrays have same length
            require(
                localChain.remoteEIDs.length == localChain.remoteOFTAddresses.length,
                "remoteEIDs and remoteOFTAddresses arrays must have same length"
            );

            // Switch to the local chain
            vm.createSelectFork(vm.rpcUrl(vm.envString(localChain.rpcEnvName)));
            vm.startBroadcast(deployer);

            // Set each remote peer
            for (uint256 j; j < localChain.remoteEIDs.length; j++) {
                uint32 remoteEID = localChain.remoteEIDs[j];
                address remoteOApp = localChain.remoteOFTAddresses[j];
                bytes32 peerAddress = bytes32(uint256(uint160(remoteOApp)));

                console.log('Setting peer:');
                console.log('  Remote EID:', remoteEID);
                console.log('  Remote OApp:', remoteOApp);

                IOAppCore(localChain.oapp).setPeer(
                    remoteEID,
                    peerAddress
                );

                console.log('  Peer set successfully');
                console.log('');
            }

            vm.stopBroadcast();
        }

        console.log('=== All Peers Set Successfully ===');
    }
}
