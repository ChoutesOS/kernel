// SPDX-License-Identifier: GPL-2.0-only
/* Tiny module used by kernel/tests/qemu-test.sh to check module signature enforcement. */
#include <linux/module.h>
#include <linux/init.h>
static int __init choutes_sigtest_init(void) { pr_info("choutes_sigtest: loaded\n"); return 0; }
static void __exit choutes_sigtest_exit(void) { }
module_init(choutes_sigtest_init);
module_exit(choutes_sigtest_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("Choutes Kernel module signature test");
