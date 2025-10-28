import "hardhat";

declare module "hardhat/types/runtime" {
  interface HardhatRuntimeEnvironment {
    viem: typeof import("@nomicfoundation/hardhat-viem/dist/src/index").viem;
  }
}
