/*
 * A trivial translation unit that gives the Apple bundle targets a compile
 * phase of their own: the Xcode generator only runs the linker for a bundle
 * target when the target compiles at least one source itself, and this file
 * carries no behaviour — the entry point is main.c inside the core.
 */
