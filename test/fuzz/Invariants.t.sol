// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {DSCEngine} from "../../src/DSCEngine.sol";
import {DeployDSC} from "../../script/DeployDSC.s.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {DecentralizedStableCoin} from "../../src/DecentralizedStableCoin.sol";
import {IERC20} from "@openzepellin/contracts/contracts/token/ERC20/IERC20.sol";
import {Handler} from "./Handler.t.sol";

contract Invariants is StdInvariant, Test {
    DeployDSC deployer;
    DSCEngine dsce;
    DecentralizedStableCoin dsc;
    HelperConfig config;
    address weth;
    address wbtc;
    Handler handler;

    function setUp() external {
        deployer = new DeployDSC();
        (dsc, dsce, config) = deployer.run();
        (,, weth, wbtc,) = config.activeNetworkConfig();
        // targetContract(address(dsce));
        handler = new Handler(dsce, dsc);
        targetContract(address(handler));
    }

    function invariant_protocolMustHaveMoreValueThanTotalSupply() public view {
        uint256 totalSupply = dsc.totalSupply();
        uint256 totalWethDeposited = IERC20(weth).balanceOf(address(dsce));
        uint256 totalWbtcDeposited = IERC20(wbtc).balanceOf(address(dsce));

        uint256 wethValue = dsce.getUsdValue(weth, totalWethDeposited);
        uint256 wbtcValue = dsce.getUsdValue(wbtc, totalWbtcDeposited);

        console.log("weth value: ", wethValue);
        console.log("wbtc value: ", wbtcValue);
        console.log("total supply: ", totalSupply);
        console.log("Times mint called: ", handler.timesMintIsCalled());

        assert(wethValue + wbtcValue >= totalSupply);
    }

    function invariant_gettersShouldNotRevert() public view {
        address user = address(handler); // Use the handler as a valid account address for user-based getters.
        address token = weth; // Use a supported collateral token because price-feed getters require a configured token.
        uint256 amount = 1 ether; // Use a nonzero token amount to exercise the price-conversion getters meaningfully.

        dsce.getLiquidationBonus();
        dsce.getPrecision();
        dsce.getAccountCollateralValue(user); // This getter needs the account whose collateral value is being queried.
        dsce.getAccountInformation(user); // This getter needs the account whose debt and collateral are being queried.
        dsce.getCollateralBalanceOfUser(user, token); // This getter needs both the account and collateral token.
        dsce.getCollateralTokenPriceFeed(token); // This getter needs a configured collateral token.
        dsce.getCollateralTokens();
        dsce.getDsc();
        dsce.getHealthFactor(user); // This getter needs the account whose health factor is being calculated.
        dsce.getLiquidationThreshold();
        dsce.getMinHealthFactor();
        dsce.getTokenAmountFromUsd(token, amount); // These conversion inputs must identify a supported token and USD amount.
        dsce.getUsdValue(token, amount); // These conversion inputs must identify a supported token and token amount.
    }
}
