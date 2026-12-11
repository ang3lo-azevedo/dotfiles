_: {
  # Intel does CPUID faulting without a hypervisor, but only with UMIP off
  boot.kernelParams = ["clearcpuid=umip"];
}
