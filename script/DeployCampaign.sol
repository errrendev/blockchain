// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

import {Script} from "forge-std/Script.sol";
import {campaignFactory} from "../src/campaign.sol";

contract DeployCampaign is Script {
    function run() external returns (campaignFactory) {
        // Private key is passed via --private-key CLI flag (no need to read from env here)
        vm.startBroadcast();

        campaignFactory factory = new campaignFactory();

        vm.stopBroadcast();

        return factory;
    }
}
