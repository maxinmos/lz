// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.22;

import "forge-std/Script.sol";
import {stdJson} from 'forge-std/StdJson.sol';
import { ILayerZeroEndpointV2 } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";
import { SetConfigParam } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/IMessageLibManager.sol";
import { UlnConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/uln/UlnBase.sol";
import { ExecutorConfig } from "@layerzerolabs/lz-evm-messagelib-v2/contracts/SendLibBase.sol";

struct ChainDetails {
    address executor;
    uint32 gracePeriod;
    address lzEndpoint; // The LayerZero endpoint address of the xERC20
    address oapp;
    address receiveLibraryAddress;
    uint32 remoteEID;
    uint8 requiredDNVCount;
    address[] requiredDVNs;
    string rpcEnvName; // The name of the RPC to use from the .env file
    address sendLibraryAddress;
}

struct LibrariesConfig {
    ChainDetails[] chainDetails;
}

/// @title LayerZero Send Configuration Script
/// @notice Defines and applies ULN (DVN) + Executor configs for cross‑chain messaging via LayerZero Endpoint V2.
contract SetConfig is Script {
    using stdJson for string;

    uint32 constant EXECUTOR_CONFIG_TYPE = 1;
    uint32 constant ULN_CONFIG_TYPE = 2;

    uint256 public deployer = vm.envUint('DEPLOYER_PRIVATE_KEY');

    function run() external {
        string memory _json = vm.readFile('./script/set-config.json');
        LibrariesConfig memory _data = abi.decode(_json.parseRaw('.'), (LibrariesConfig));
        uint256 _chainAmount = _data.chainDetails.length;

        for (uint256 i; i < _chainAmount; i++) {
            ChainDetails memory _chainDetails = _data.chainDetails[i];

            address endpoint = _chainDetails.lzEndpoint;    // LayerZero Endpoint address
            address oapp = _chainDetails.oapp;           // Your OApp contract address

            // Library addresses
            address sendLib = _chainDetails.sendLibraryAddress;    // SendUln302 address
            address receiveLib = _chainDetails.receiveLibraryAddress; // ReceiveUln302 address

            // Chain configurations
            uint32 remoteEid = _chainDetails.remoteEID;         // Remote chain EID

            uint8 requiredDNVCount = _chainDetails.requiredDNVCount;
            address[] memory requiredDVNs = _chainDetails.requiredDVNs;

            address executor = _chainDetails.executor;

            vm.createSelectFork(vm.rpcUrl(vm.envString(_chainDetails.rpcEnvName)));

            console.log('=== Setting LayerZero Configurations ===');
            console.log('OApp Address:', oapp);
            console.log('LZ Endpoint:', endpoint);
            console.log('Send Library Address:', sendLib);
            console.log('Receive Library Address:', receiveLib);
            console.log('Remote EID:', remoteEid);
            console.log('Required DVN Count:', requiredDNVCount);
            // console.log('Required DVNs:', requiredDVNs);
            console.log('Executor Address:', executor);
            console.log('');

            /// @notice ULNConfig defines security parameters (DVNs + confirmation threshold)
            /// @notice Send config requests these settings to be applied to the DVNs and Executor
            /// @dev 0 values will be interpretted as defaults, so to apply NIL settings, use:
            /// @dev uint8 internal constant NIL_DVN_COUNT = type(uint8).max;
            /// @dev uint64 internal constant NIL_CONFIRMATIONS = type(uint64).max;
            UlnConfig memory uln = UlnConfig({
                confirmations:        15,                                      // minimum block confirmations required
                requiredDVNCount:     requiredDNVCount,                                       // number of DVNs required
                requiredDVNs:        requiredDVNs, // sorted list of required DVN addresses
                optionalDVNCount:     type(uint8).max,                         // optional DVNs count, uint8
                optionalDVNThreshold: 0,                                       // optional DVN threshold
                optionalDVNs:        new address[](0)                          // sorted list of optional DVNs
            });

            /// @notice ExecutorConfig sets message size limit + fee‑paying executor
            ExecutorConfig memory exec = ExecutorConfig({
                maxMessageSize: 10000,                                       // max bytes per cross-chain message
                executor:       executor                           // address that pays destination execution fees
            });

            bytes memory encodedUln  = abi.encode(uln);
            bytes memory encodedExec = abi.encode(exec);

            SetConfigParam[] memory sendParams = new SetConfigParam[](2);
            sendParams[0] = SetConfigParam(remoteEid, EXECUTOR_CONFIG_TYPE, encodedExec);
            sendParams[1] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, encodedUln);

            SetConfigParam[] memory receiveParams = new SetConfigParam[](1);
            receiveParams[0] = SetConfigParam(remoteEid, ULN_CONFIG_TYPE, encodedUln);

            vm.startBroadcast(deployer);
            ILayerZeroEndpointV2(endpoint).setConfig(oapp, sendLib, sendParams);
            ILayerZeroEndpointV2(endpoint).setConfig(oapp, receiveLib, receiveParams);
            vm.stopBroadcast();
        }
    }

}