// SPDX-License-Identifier: MIT

pragma solidity ^0.8.28;

contract campaignFactory {
    address[] public deployedCampaigns;

    event campaignCreated(
        string title,
        uint requiredAmount,
        address indexed owner,
        address campaignAddress, 
        string imgUrl,
        uint indexed timeStamp, 
        string indexed category, 
        string campaignStory
    );

    function createCampaign(
        string memory campaignTitle,
        uint requireCampaignAmount,
        string memory imgUrl,
        string memory campaignCategory,
        string memory campaignStory
    ) public {
        Campaign newCampaign = new Campaign(
            campaignTitle,
            requireCampaignAmount,
            imgUrl,
            campaignStory
        );

        deployedCampaigns.push(address(newCampaign));

        emit campaignCreated(
            campaignTitle,
            requireCampaignAmount,
            msg.sender,
            address(newCampaign),
            imgUrl,
            block.timestamp,
            campaignCategory,
            campaignStory
        );
    }
}

contract Campaign {
    string public title;
    uint public requiredAmount;
    string public image;
    string public story;
    address payable public owner;
    uint public receivedAmount;

    event donated(
        address indexed donar,
        uint indexed amount,
        uint indexed timeStamp
    );

    constructor(
        string memory campaignTitle,
        uint requireCampaignAmount,
        string memory imgUrl,
        string memory campaignStory
    ) {
        title = campaignTitle;
        requiredAmount = requireCampaignAmount;
        image = imgUrl;
        story = campaignStory;
        owner = payable(msg.sender);
    }

    function donate() public payable {
        require(msg.value > 0, "Send some ETH");
        require(requiredAmount > receivedAmount, "Required Amount Fullfiled");

        (bool sent, ) = owner.call{value: msg.value}("");
        require(sent, "Transfer failed"); 

        receivedAmount += msg.value;
        emit donated(msg.sender, msg.value, block.timestamp);
    }
}
