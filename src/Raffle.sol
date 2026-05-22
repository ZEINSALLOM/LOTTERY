//SPDX-License-Identifier:MIT
pragma solidity 0.8.19;
import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
/**
 * @title A smart contract for a raffle system
 * @author zein sallom
 * @notice this contract is for creating a raffle system where users can enter by paying an entrance fee, and a winner can be picked randomly.
 * @dev implements Chainlink vrfv2.5 for randomness and Chainlink keepers for automation.
 */

contract Raffle is VRFConsumerBaseV2Plus{
    /**Errors */
        error Raffle__NotEnoughETHEntered();
        error Raffle__TransferFailed();
        error Raffle__RaffleNotOpen();
        error Raffle__UpkeepNotNeeded(uint256 currentBalance, uint256 numPlayers, uint256 raffleState);

        enum RaffleState{
            OPEN,
            CALCULATING
        }



    uint16 private constant REQUEST_CONFIRMATIONS=3;
    uint32 private constant NUM_WORDS=1;
    uint256 private immutable I_ENTRANCEFEE;
    uint256 private immutable I_INTERVAL;
    bytes32 private immutable I_KEYHASH;
    uint256 private immutable I_SUBSCRIPTIONID;
    uint32 private immutable I_CALLBACKGASLIMIT;
    address payable[] private s_players;
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    RaffleState private s_raffleState;

    event RaffleEntered(address indexed player);
    event RecentWinner(address indexed winner);
    event RequestRaffleWinner(uint256 indexed requestId);


    constructor(uint256 entrancefee,uint256 interval,address vrfCoordinatorV2, bytes32 gasLane,uint256 subscriptionId, uint32 callbackGasLimit)
     VRFConsumerBaseV2Plus(vrfCoordinatorV2){
        I_ENTRANCEFEE=entrancefee;
        I_INTERVAL=interval;
        s_lastTimeStamp=block.timestamp;
        I_KEYHASH=gasLane;
        I_SUBSCRIPTIONID=subscriptionId;
        I_CALLBACKGASLIMIT=callbackGasLimit;
         s_raffleState=RaffleState.OPEN;

    }
    function enterRaffle() public payable{
       // require(msg.value>=I_ENTRANCEFEE,"Not enough ETH sent, check the entrance fee");
       if(msg.value<I_ENTRANCEFEE){
        revert Raffle__NotEnoughETHEntered();
       }
      // require(msg.value>=I_ENTRANCEFEE,Raffle__NotEnoughETHEntered());0.8.26 and above allows custom errors to be used in require statements, but in 0.8.19 we need to use revert statements for custom errors.
    if(s_raffleState!=RaffleState.OPEN){
        revert Raffle__RaffleNotOpen();
    }

    s_players.push(payable(msg.sender));
    emit RaffleEntered(msg.sender);

    }
     function checkUpkeep(bytes memory /* checkData */ )
        public
        view
        returns (bool upkeepNeeded, bytes memory /* performData */ ){
        bool isOpen=(s_raffleState==RaffleState.OPEN);
        bool timePassed=((block.timestamp-s_lastTimeStamp)>I_INTERVAL);
        bool hasPlayers=(s_players.length>0);
        bool hasBalance=(address(this).balance>0);
        bool upkeepNeeded=(isOpen && timePassed && hasPlayers && hasBalance);
         return (upkeepNeeded,"0x0");}
 /**
     * @dev Once `checkUpkeep` is returning `true`, this function is called
     * and it kicks off a Chainlink VRF call to get a random winner.
     */
    function performUpkeep(bytes calldata /* performData */ ) external  {
        (bool upkeepNeeded,) = checkUpkeep("");
        // require(upkeepNeeded, "Upkeep not needed");
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(address(this).balance, s_players.length, uint256(s_raffleState));
        }
        s_raffleState=RaffleState.CALCULATING;
        VRFV2PlusClient.RandomWordsRequest memory request=VRFV2PlusClient.RandomWordsRequest({
            keyHash: I_KEYHASH,
            subId: I_SUBSCRIPTIONID,
            requestConfirmations: REQUEST_CONFIRMATIONS,
            callbackGasLimit: I_CALLBACKGASLIMIT,
            numWords: NUM_WORDS,
            extraArgs: VRFV2PlusClient._argsToBytes(
                    // Set nativePayment to true to pay for VRF requests with Sepolia ETH instead of LINK
                    VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
                )   
            });
            uint256 requestid= s_vrfCoordinator.requestRandomWords(request);
            emit RequestRaffleWinner(requestid);
        }

    function fulfillRandomWords(uint256, /* requestId */ uint256[] calldata randomWords) internal override{
        uint256 indexOfWinner=randomWords[0] % s_players.length;
        address payable recentWinner=s_players[indexOfWinner];
        s_recentWinner=recentWinner;
        s_raffleState=RaffleState.OPEN;
        s_players=new address payable[](0);
        s_lastTimeStamp=block.timestamp;
        emit RecentWinner(recentWinner);


    (bool success,)=recentWinner.call{value:address(this).balance}("");

    if(!success){
        revert Raffle__TransferFailed();  
    } 
    
        
    }
    function getentancefee() external view returns(uint256){
    return I_ENTRANCEFEE;
}
    function getPlayer(uint256 index) external view returns(address){
        return s_players[index];
    }
    function getRecentWinner() external view returns(address){
        return s_recentWinner;
    }
    function getRaffleState() external view returns(RaffleState){
        return s_raffleState;
    }
    function getNumWords() external pure returns(uint256){
        return NUM_WORDS;
    }
    function getNumberOfPlayers() external view returns(uint256){
        return s_players.length;
    }
     function getLatestTimeStamp() external view returns(uint256){
        return s_lastTimeStamp;
     }
}
