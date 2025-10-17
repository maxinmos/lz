// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.22;

import "forge-std/Script.sol";
import {stdJson} from 'forge-std/StdJson.sol';
import { ILayerZeroEndpointV2 } from "@layerzerolabs/lz-evm-protocol-v2/contracts/interfaces/ILayerZeroEndpointV2.sol";

struct ChainDetails {
    uint32 remoteEID;
    uint32 gracePeriod;
    address lzEndpoint; // The LayerZero endpoint address of the xERC20
    address oapp;
    address receiveLibraryAddress;
    string rpcEnvName; // The name of the RPC to use from the .env file
    address sendLibraryAddress;
}

struct LibrariesConfig {
    ChainDetails[] chainDetails;
}

/// @title LayerZero Library Configuration Script
/// @notice Sets up send and receive libraries for OApp messaging
contract SetLibraries is Script {
    using stdJson for string;

    uint256 public deployer = vm.envUint('DEPLOYER_PRIVATE_KEY');

    function run() external {
        string memory _json = vm.readFile('./script/libraries-config.json');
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
            uint32 gracePeriod = _chainDetails.gracePeriod; // Grace period for library switch

            vm.createSelectFork(vm.rpcUrl(vm.envString(_chainDetails.rpcEnvName)));

            console.log('=== Setting LayerZero Libraries ===');
            console.log('OApp Address:', oapp);
            console.log('LZ Endpoint:', endpoint);
            console.log('Send Library Address:', sendLib);
            console.log('Receive Library Address:', receiveLib);
            console.log('Remote EID:', remoteEid);
            console.log('Grace Period:', gracePeriod);
            console.log('');

            vm.startBroadcast(deployer);

            // Set send library for outbound messages
            ILayerZeroEndpointV2(endpoint).setSendLibrary(
                oapp,
                remoteEid,
                sendLib
            );

            // Set receive library for inbound messages
            ILayerZeroEndpointV2(endpoint).setReceiveLibrary(
                oapp,
                remoteEid,
                receiveLib,
                gracePeriod
            );

            vm.stopBroadcast();
        }
    }
}