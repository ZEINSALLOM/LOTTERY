// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {Script} from "forge-std/Script.sol";
import {Raffle} from "../src/Raffle.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {CreateSubscription,FundSubscription,AddConsumer} from "./Interaction.s.sol";


contract DeployRaffle is Script, HelperConfig {
    function run() external {
      
       
    }
    function deployRaffle() external returns(Raffle,HelperConfig){
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config =helperConfig.getConfig();
        if(config.subscriptionId==0){
            CreateSubscription create_Subscription = new CreateSubscription();
           ( config.subscriptionId,config.vrfCoordinatorV2)= create_Subscription.createSubscription(config.vrfCoordinatorV2);
             FundSubscription fund_Subscription = new FundSubscription();
            fund_Subscription.fundSubscription(config.vrfCoordinatorV2,config.subscriptionId,config.linkToken);
           
        }
        vm.startBroadcast();
        Raffle raffle = new Raffle(
            config.entranceFee,
            config.interval,
            config.vrfCoordinatorV2,
            config.gasLane,
            config.subscriptionId,
            config.callbackGasLimit
        );
         vm.stopBroadcast();
            AddConsumer add_Consumer = new AddConsumer();
            //dont use vm.startBroadcast() here because we are already add it in Interaction.s.sol 
            add_Consumer.addConsumer(config.vrfCoordinatorV2,config.subscriptionId,address(raffle));
         return (raffle,helperConfig);
       
    }
}