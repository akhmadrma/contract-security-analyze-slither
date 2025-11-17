pragma solidity ^0.8.30;

contract DecentralizedCrowdfunding {
    struct Campaign {
        address payable owner;
        uint256 goal;
        uint256 deadline;
        uint256 fundsRaised;
        bool claimed;
        address[] contributors;
        mapping(address => uint256) contributions;
    }

    uint256 public numCampaigns;
    mapping(uint256 => Campaign) public campaigns;

    event CampaignCreated(uint256 indexed campaignId, address owner, uint256 goal, uint256 deadline);
    event ContributionMade(uint256 indexed campaignId, address contributor, uint256 amount);
    event FundsClaimed(uint256 indexed campaignId, uint256 amount);

    error InvalidGoal();
    error CampaignEnded();
    error InvalidContribution();
    error NoContributionMade();
    error CampaignNotEnded();
    error GoalReached();
    error GoalNotReached();
    error FundsAlreadyClaimed();

    function createCampaign(uint256 _goal, uint256 _duration) public {
        if (_goal == 0) revert InvalidGoal();
        uint256 deadline = block.timestamp + _duration;
        Campaign storage newCampaign = campaigns[numCampaigns++];
        newCampaign.owner = payable(msg.sender);
        newCampaign.goal = _goal;
        newCampaign.deadline = deadline;
        newCampaign.fundsRaised = 0;
        newCampaign.claimed = false;
        emit CampaignCreated(numCampaigns, msg.sender, _goal, deadline);
    }

    function contribute(uint256 _campaignId) public payable {
        Campaign storage campaign = campaigns[_campaignId];
        if (block.timestamp >= campaign.deadline) revert CampaignEnded();
        if (msg.value == 0) revert InvalidContribution();
        
        campaign.fundsRaised += msg.value;
        campaign.contributions[msg.sender] += msg.value;
        campaign.contributors.push(msg.sender);
        emit ContributionMade(_campaignId, msg.sender, msg.value);
    }

    function claimFunds(uint256 _campaignId) public {
        Campaign storage campaign = campaigns[_campaignId];
        if (block.timestamp < campaign.deadline) revert CampaignNotEnded();
        if (campaign.fundsRaised < campaign.goal) revert GoalNotReached();
        if (campaign.claimed) revert FundsAlreadyClaimed();
        
        campaign.owner.transfer(campaign.fundsRaised);
        campaign.claimed = true;
        emit FundsClaimed(_campaignId, campaign.fundsRaised);
    }

    function withdrawContribution(uint256 _campaignId) public {
        Campaign storage campaign = campaigns[_campaignId];
        if(campaign.contributions[msg.sender] == 0) {
            revert NoContributionMade();
        }

        payable(msg.sender).transfer(campaign.contributions[msg.sender]);
        campaign.contributions[msg.sender] = 0;
    }

    function refundCampaign(uint256 _campaignId) public {
        Campaign storage campaign = campaigns[_campaignId];
        if (block.timestamp < campaign.deadline) revert CampaignNotEnded();
        if (campaign.fundsRaised >= campaign.goal) revert GoalReached();

        uint256 contributors = campaign.contributors.length;

        for(uint256 i = 0; i < contributors; i++) {
            address contributorAddress = campaign.contributors[i];
            uint256 contributedAmount = campaign.contributions[contributorAddress];
            if(contributedAmount > 0) {
                payable(contributorAddress).transfer(contributedAmount);
                campaign.contributions[contributorAddress] = 0;
            }
        }
    }
}
