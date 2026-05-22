//SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {Script,console} from "forge-std/Script.sol";
import {HelperConfig,CodeConstants} from "./HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

contract CreateSubscription is Script {

    function createSubscriptionUsingConfig() public returns(uint256,address)  {
       HelperConfig helperConfig = new HelperConfig();
       address vrfCoordinator=helperConfig.getConfig().vrfCoordinatorV2;
       (uint256 subscriptionId,) =createSubscription(vrfCoordinator);
       return (subscriptionId,vrfCoordinator);
    }
    function createSubscription(address vrfCoordinator) public returns (uint256,address) {
        vm.startBroadcast();
        uint256 subscriptionId = VRFCoordinatorV2_5Mock(vrfCoordinator).createSubscription();
        vm.stopBroadcast();
        console.log("Subscription ID:", subscriptionId);
        console.log("please update the subscriptionId in HelperConfig.s.sol with the above subscription ID for local testing");
        return (subscriptionId,vrfCoordinator);
       
    }
    function run() external returns (uint64) {
        createSubscriptionUsingConfig();
   
    }
    
}
contract FundSubscription is Script ,CodeConstants{
    uint256 public constant FUND_AMOUNT = 1 ether;
    function fundSubscriptionUsingConfig() public  {
       HelperConfig helperConfig = new HelperConfig();
       address vrfCoordinator=helperConfig.getConfig().vrfCoordinatorV2;
       uint256 subscriptionId=helperConfig.getConfig().subscriptionId;
       address linkToken=helperConfig.getConfig().linkToken;
       fundSubscription(vrfCoordinator,subscriptionId,linkToken);
       
       
    }
    function fundSubscription(address vrfCoordinator,uint256 subscriptionId,address linkToken) public  {
    
        console.log("Subscription ID:", subscriptionId);
        console.log("VRF Coordinator:", vrfCoordinator);
        console.log("Link Token:", linkToken);
        console.log("chinId:", block.chainid);
        console.log("Funded with 1 ether");
        if(block.chainid == ANVIL_CHAINID) {
            vm.startBroadcast();
           VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subscriptionId, FUND_AMOUNT);
            vm.stopBroadcast();
        } else {
            vm.startBroadcast();
            LinkToken(linkToken).transferAndCall(
                vrfCoordinator,
                FUND_AMOUNT,
                abi.encode(subscriptionId)
            );
            vm.stopBroadcast();
        }
       
    }
    function run() external  {
        fundSubscriptionUsingConfig();
   
    }
    
}
contract AddConsumer is Script {
    function addConsumerUsingConfig(address mostRecentRaffleContract) public  {
       HelperConfig helperConfig = new HelperConfig();
       address vrfCoordinator=helperConfig.getConfig().vrfCoordinatorV2;
       uint256 subscriptionId=helperConfig.getConfig().subscriptionId;
       addConsumer(vrfCoordinator,subscriptionId,mostRecentRaffleContract);
       
       
    }
    function addConsumer(address vrfCoordinator,uint256 subscriptionId,address consumerAddress) public  {
    
        console.log("Subscription ID:", subscriptionId);
        console.log("VRF Coordinator:", vrfCoordinator);
        console.log("Consumer Address:", consumerAddress);//contract address of the raffle contract
        console.log("chinId:", block.chainid);
        vm.startBroadcast();
        VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(subscriptionId, consumerAddress);
        vm.stopBroadcast();
       
    }
    function run() external  {
        address mostRecentRaffleContract=DevOpsTools.get_most_recent_deployment("Raffle", block.chainid);
        addConsumerUsingConfig(mostRecentRaffleContract);
   
    }
   
    
}