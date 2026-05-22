// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;
import {Test} from "forge-std/Test.sol";
import {Raffle} from "../../src/Raffle.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {Vm} from "forge-std/Vm.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";


contract RaffleTest is Test {

    event RaffleEntered(address indexed player);
    event RecentWinner(address indexed winner);


    Raffle public raffle;
    DeployRaffle public deployer;
    HelperConfig public helperConfig;
    uint256 entranceFee;
    uint256 interval;
    address vrfCoordinatorV2;
    bytes32 gasLane;
    uint256 subscriptionId;
    uint32 callbackGasLimit;
    address public PLAYER = makeAddr("player");
    uint256 public constant ENTRANCE_FEE= 10 ether;

    function setUp() external {
        deployer = new DeployRaffle();
        (raffle,helperConfig) = deployer.deployRaffle();
        HelperConfig.NetworkConfig memory config =helperConfig.getConfig();
        entranceFee=config.entranceFee;
        interval=config.interval;
        vrfCoordinatorV2= config.vrfCoordinatorV2;
        gasLane=config.gasLane;
        subscriptionId=config.subscriptionId;
        callbackGasLimit=config.callbackGasLimit;
        vm.deal(PLAYER,ENTRANCE_FEE);
    }

    function testInitialRaffleStateIsOpen() public {
        Raffle.RaffleState expected = Raffle.RaffleState.OPEN;
        Raffle.RaffleState actual = raffle.getRaffleState();
        assertEq(uint256(expected), uint256(actual));
       // assertEq(raffle.getRaffleState(), Raffle.RaffleState.OPEN);
    }
    function testRaffleRejectsWhenNotEnoughETH() public {
        vm.prank(PLAYER);
        vm.expectRevert(Raffle.Raffle__NotEnoughETHEntered.selector);
        raffle.enterRaffle();
    }

    function testRaffleRecordsPlayerEntry() public {
        vm.prank(PLAYER);
        
        raffle.enterRaffle{value: entranceFee}();
        address recordedPlayer = raffle.getPlayer(0);
        assertEq(recordedPlayer, PLAYER);
    }
    function testEnterRaffleEmitsEvent() public {
        vm.prank(PLAYER);
        vm.expectEmit(true, false, false, false,address(raffle));
        emit RaffleEntered(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
    }
    function testDontAllowEntryWhenRaffleIsCalculating() external {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        // Simulate the upkeep process that changes the state to CALCULATING
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffle.performUpkeep("");
        vm.expectRevert(Raffle.Raffle__RaffleNotOpen.selector);
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
    }
    function testUpkeepFailsIfItHasNoBalance() public {
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        assertFalse(upkeepNeeded);// or assertEq(upkeepNeeded, false); or assert(upkeepNeeded == false); or assert(!upkeepNeeded);


    }
    function testUpkeepFailsIfRaffleNotOpen() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        raffle.performUpkeep("");
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        assertFalse(upkeepNeeded);
    }
    function testUpKeepSucceedsWhenConditionsMet() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        assertTrue(upkeepNeeded);// or assertEq(upkeepNeeded, true); or assert(upkeepNeeded == true); or assert(upkeepNeeded);
    }
    function testPerformUpkeepCanOnlyRanIfCheckUpkeepIsTrue() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
       /* (bool success, ) = address(raffle).call(abi.enasdfs);
        assert(success);*/
        raffle.performUpkeep("");

 
}
function testPerformUpkeepRevertsIfCheckUpkeepIsFalse() public {
       uint256 currentBalance = 0;
        uint256 currentPlayers = 0;
        Raffle.RaffleState currentState = raffle.getRaffleState();
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        currentBalance += entranceFee;
        currentPlayers += 1;
      vm.expectRevert(Raffle.Raffle__UpkeepNotNeeded.selector);
        raffle.performUpkeep("");
        assertEq(currentBalance, 0);
        assertEq(currentPlayers, 0);
        assertEq(uint256(currentState), uint256(Raffle.RaffleState.OPEN));
}
    function testPerformUpkeepUpdatesRaffleStateAndEmitsRequestId() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        vm.recordLogs();
        raffle.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];
        Raffle.RaffleState expectedState = raffle.getRaffleState();
        assert(uint256(requestId)>=0);
        assert(uint256(expectedState) == 1);
    }
    function testFullfillRandomWordsCanOnlyBeCalledAfterPerformUpkeep(uint256 randomRequestId) public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinatorV2).fulfillRandomWords(randomRequestId,address(raffle));

}
}