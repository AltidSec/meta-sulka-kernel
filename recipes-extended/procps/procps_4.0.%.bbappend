FILESEXTRAPATHS:prepend:sulka-hardening := "${THISDIR}/${PN}:"

SRC_URI:append:sulka-hardening = " file://sulka-sysctl.conf"

do_install:append:sulka-hardening () {
        cat ${UNPACKDIR}/sulka-sysctl.conf >> ${D}${sysconfdir}/sysctl.conf

        # The hardened kernel has no kernel.core_pattern, so set it only
        # if the kernel hardening is disabled.
        if [ "${SULKA_HARDEN_KERNEL}" != "1" ]; then
                echo "kernel.core_pattern = |/bin/false" >> ${D}${sysconfdir}/sysctl.conf
        fi
}

# ptrace_scope 3 disables ptrace entirely, and it cannot be lowered at runtime
# once set. With debugging enabled, use scope 1 instead: a process can trace its
# own descendants and the processes that allow it with prctl(PR_SET_PTRACER),
# and attaching to any other process needs CAP_SYS_PTRACE. Also write core
# dumps to /tmp, named after the program and the process ID. By default, the
# kernel writes them to the working directory of the crashed process, which is
# often on the read-only root file system. This must come after the append above
# that installs the settings.
do_install:append:sulka-enable-debugging () {
        sed -i 's/^kernel\.yama\.ptrace_scope = 3$/kernel.yama.ptrace_scope = 1/' ${D}${sysconfdir}/sysctl.conf
        if ! grep -qx 'kernel.yama.ptrace_scope = 1' ${D}${sysconfdir}/sysctl.conf; then
                bbfatal "SULKA_ENABLE_DEBUGGING could not set kernel.yama.ptrace_scope to 1 in sysctl.conf"
        fi
        echo "kernel.core_pattern = /tmp/core.%e.%p" >> ${D}${sysconfdir}/sysctl.conf
}
