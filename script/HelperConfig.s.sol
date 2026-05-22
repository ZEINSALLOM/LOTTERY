// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;


import {Script,console} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";


abstract contract CodeConstants {
    /** Chainlink VRF Variables
     */
    uint96 public constant BASE_FEE = 0.25 ether;
    uint96 public constant GAS_PRICE_LINK = 1e9; // 0.000000001 LINK per gas
    int64 public constant MOCK_WEI_PER_UNIT_LINK= 1e18; // 1 LINK = 1 ETH for mock
      
    uint256 public constant SEPOLIA_CHAINID = 11155111;
    uint256 public constant ANVIL_CHAINID = 31337;
}

contract HelperConfig is  CodeConstants,Script {
    error HelperConfig__InvalidChinId();
    NetworkConfig public activeNetworkConfig;

    struct NetworkConfig {
        uint256 entranceFee;
        uint256 interval;
        address vrfCoordinatorV2;
        bytes32 gasLane;
        uint256 subscriptionId;
        uint32 callbackGasLimit;
        address linkToken;
    }
    mapping(uint256 => NetworkConfig) public networkConfigs;

    constructor() {
        networkConfigs[ANVIL_CHAINID] = getOrCreateAnvilEthConfig();
        activeNetworkConfig = networkConfigs[ANVIL_CHAINID];
      networkConfigs[SEPOLIA_CHAINID] = getSepoliaEthConfig();
       activeNetworkConfig = networkConfigs[SEPOLIA_CHAINID];
    }
    function getConfigByChainId(uint256 chainId) public  returns (NetworkConfig memory) {
        console.log("chainId:", chainId);
        console.log("vrfCoordinatorV2:", networkConfigs[chainId].vrfCoordinatorV2);
        if (networkConfigs[chainId].vrfCoordinatorV2 != address(0)) {
            return networkConfigs[chainId];
            }else if (chainId == ANVIL_CHAINID) {
            return getOrCreateAnvilEthConfig();
            }else {
            revert HelperConfig__InvalidChinId();
        }
    }
    function getConfig() public  returns (NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }
    

    function getSepoliaEthConfig() public  returns (NetworkConfig memory) {
        return
            NetworkConfig({
                entranceFee: 0.01 ether,
                interval: 30,
                vrfCoordinatorV2: 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B,
                gasLane: 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae,
                subscriptionId: 0,
                callbackGasLimit: 500000,
                linkToken: 0x779877A7B0D9E8603169DdbD7836e478b4624789
            });
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        console.log(activeNetworkConfig.vrfCoordinatorV2);
        if (activeNetworkConfig.vrfCoordinatorV2 != address(0)) {
            return activeNetworkConfig;
        }
        // Create a new VRF Coordinator
        // Create a new subscription
        // Fund the subscription
        // Return the network config

        vm.startBroadcast();
         VRFCoordinatorV2_5Mock vRFCoordinatorV2_5Mock = new VRFCoordinatorV2_5Mock(BASE_FEE, GAS_PRICE_LINK,MOCK_WEI_PER_UNIT_LINK);
            LinkToken linkToken = new LinkToken();
            console.log("VRF Coordinator deployed at:", address(vRFCoordinatorV2_5Mock));
             uint256 subscriptionId1 = vRFCoordinatorV2_5Mock.createSubscription();

        vm.stopBroadcast();
        activeNetworkConfig = NetworkConfig({
            entranceFee: 0.01 ether,
            interval: 30,
            vrfCoordinatorV2: address(vRFCoordinatorV2_5Mock),
            gasLane: 0x474e34a077df58807dbe9c96d3c009b23b3c6d0cce433e59bbf5b34f823bc56c,
            subscriptionId: subscriptionId1,
            callbackGasLimit: 500000,
            linkToken: address(linkToken)
        });
        return activeNetworkConfig;

        
    }
}