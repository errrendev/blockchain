// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Test, console} from "forge-std/Test.sol";
import {campaignFactory, Campaign} from "../src/campaign.sol";

contract CampaignFactoryTest is Test {
    campaignFactory public factory;

    // Test addresses
    address public owner = makeAddr("owner");
    address public donor = makeAddr("donor");

    function setUp() public {
        // Deploy a fresh factory before each test
        factory = new campaignFactory();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Factory Tests
    // ─────────────────────────────────────────────────────────────────────────

    function test_FactoryDeployedSuccessfully() public view {
        // A fresh factory should have zero campaigns deployed
        // We verify by checking that accessing index 0 reverts (array is empty)
        // This is tested separately in test_FactoryRevertIf_InvalidCampaignIndex
        // Here we just confirm the factory is deployed and callable
        assertTrue(
            address(factory) != address(0),
            "Factory should be deployed"
        );
    }

    function test_CreateCampaignAddsToDeployedList() public {
        vm.prank(owner);
        factory.createCampaign(
            "Save the Rainforest",
            10 ether,
            "https://img.example.com/rain.jpg",
            "environment",
            "Help us save the Amazon rainforest."
        );

        address campaignAddr = factory.deployedCampaigns(0);
        assertTrue(
            campaignAddr != address(0),
            "Campaign address should not be zero"
        );
    }

    function test_CreateMultipleCampaigns() public {
        vm.startPrank(owner);
        factory.createCampaign(
            "Campaign 1",
            1 ether,
            "img1.jpg",
            "tech",
            "Story 1"
        );
        factory.createCampaign(
            "Campaign 2",
            2 ether,
            "img2.jpg",
            "art",
            "Story 2"
        );
        factory.createCampaign(
            "Campaign 3",
            3 ether,
            "img3.jpg",
            "health",
            "Story 3"
        );
        vm.stopPrank();

        // All 3 should be recorded
        address addr0 = factory.deployedCampaigns(0);
        address addr1 = factory.deployedCampaigns(1);
        address addr2 = factory.deployedCampaigns(2);

        assertTrue(addr0 != address(0));
        assertTrue(addr1 != address(0));
        assertTrue(addr2 != address(0));
        assertTrue(addr0 != addr1);
        assertTrue(addr1 != addr2);
    }

    function test_CreateCampaignEmitsEvent() public {
        vm.prank(owner);

        vm.expectEmit(true, false, false, false); // check only indexed owner
        emit campaignFactory.campaignCreated(
            "Save the Rainforest",
            10 ether,
            owner,
            address(0), // can't predict campaign address
            "https://img.example.com/rain.jpg",
            block.timestamp,
            "environment",
            "Help us save the Amazon rainforest."
        );

        factory.createCampaign(
            "Save the Rainforest",
            10 ether,
            "https://img.example.com/rain.jpg",
            "environment",
            "Help us save the Amazon rainforest."
        );
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Campaign Contract Tests
    // ─────────────────────────────────────────────────────────────────────────

    // Helper: create a Campaign via factory with a given owner
    function _deployCampaign(
        address _owner,
        string memory _title,
        uint256 _amount
    ) internal returns (Campaign) {
        vm.prank(_owner);
        factory.createCampaign(
            _title,
            _amount,
            "img.jpg",
            "general",
            "A story."
        );
        address campaignAddr = factory.deployedCampaigns(0);
        return Campaign(campaignAddr);
    }

    function test_CampaignStoredFieldsCorrectly() public {
        Campaign camp = _deployCampaign(
            owner,
            "Clean Water Initiative",
            5 ether
        );

        assertEq(camp.title(), "Clean Water Initiative");
        assertEq(camp.requiredAmount(), 5 ether);
        assertEq(camp.image(), "img.jpg");
        assertEq(camp.story(), "A story.");
        // owner is the address that called createCampaign (vm.prank(owner))
        assertEq(camp.owner(), owner);
        assertEq(camp.receivedAmount(), 0);
    }

    function test_DonationIncreasesReceivedAmount() public {
        Campaign camp = _deployCampaign(owner, "Clean Water", 10 ether);

        vm.deal(donor, 5 ether);
        vm.prank(donor);
        camp.donate{value: 2 ether}();

        assertEq(camp.receivedAmount(), 2 ether);
    }

    function test_DonationSendsETHToOwner() public {
        Campaign camp = _deployCampaign(owner, "Clean Water", 10 ether);

        uint256 ownerBalanceBefore = owner.balance;

        vm.deal(donor, 5 ether);
        vm.prank(donor);
        camp.donate{value: 3 ether}();

        assertEq(owner.balance, ownerBalanceBefore + 3 ether);
    }

    function test_DonationEmitsDonatedEvent() public {
        Campaign camp = _deployCampaign(owner, "Clean Water", 10 ether);

        vm.deal(donor, 5 ether);
        vm.prank(donor);

        vm.expectEmit(true, true, true, true);
        emit Campaign.donated(donor, 2 ether, block.timestamp);

        camp.donate{value: 2 ether}();
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Revert / Edge Case Tests
    // ─────────────────────────────────────────────────────────────────────────

    function test_RevertIf_ZeroDonation() public {
        Campaign camp = _deployCampaign(owner, "Clean Water", 10 ether);

        vm.deal(donor, 1 ether);
        vm.prank(donor);

        vm.expectRevert(bytes("Send some ETH"));
        camp.donate{value: 0}();
    }

    function test_RevertIf_RequiredAmountAlreadyFulfilled() public {
        Campaign camp = _deployCampaign(owner, "Small Campaign", 1 ether);

        // Donate enough to fill the goal
        vm.deal(donor, 5 ether);
        vm.prank(donor);
        camp.donate{value: 1 ether}();

        // Second donation should fail
        vm.prank(donor);
        vm.expectRevert(bytes("Required Amount Fullfiled"));
        camp.donate{value: 1 ether}();
    }

    function test_FactoryRevertIf_InvalidCampaignIndex() public view {
        // Accessing an index that doesn't exist should revert
        // (array out of bounds in Solidity auto-reverts)
        try factory.deployedCampaigns(0) returns (address) {
            // If it doesn't revert, the array was unexpectedly populated
            revert("Should have reverted");
        } catch {
            // Expected: index out of bounds
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // Fuzz Tests
    // ─────────────────────────────────────────────────────────────────────────

    function testFuzz_DonateAnyAmount(uint256 amount) public {
        // Bound to valid range: 1 wei to 100 ether (well below required 1000 ether)
        amount = bound(amount, 1, 100 ether);

        Campaign camp = _deployCampaign(owner, "Fuzz Campaign", 1000 ether);

        vm.deal(donor, amount);
        vm.prank(donor);
        camp.donate{value: amount}();

        assertEq(camp.receivedAmount(), amount);
    }

    function testFuzz_CreateCampaignWithAnyAmount(
        uint256 requiredAmount
    ) public {
        requiredAmount = bound(requiredAmount, 1, type(uint256).max);

        vm.prank(owner);
        factory.createCampaign(
            "Fuzz",
            requiredAmount,
            "img.jpg",
            "cat",
            "story"
        );

        address campaignAddr = factory.deployedCampaigns(0);
        Campaign camp = Campaign(campaignAddr);

        assertEq(camp.requiredAmount(), requiredAmount);
    }
}
