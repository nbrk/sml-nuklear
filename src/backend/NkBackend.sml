(*! NkBackend.sml — selection of the default platform.
 *
 * The single line linking the core to a concrete implementation.
 * For another platform, it is enough to replace NkPlatformAllegro.
 *)

structure NkBackend = NkBackendFn (NkPlatformAllegro)
