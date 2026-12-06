//! What xmip-service says it is, linked into it on Windows in one resource
//! file: the Xmip icon with the node's badge, which `Sync-XmipEstate -Brand`
//! makes in `asset/brand/icon`, and its version resource, its description
//! `xmip-core-node`'s `executable` (ADR-0053, amendment 2026-12-06).

fn main() {
    if let Err(problem) = xmip_node::executable::linked(
        env!("CARGO_PKG_NAME"),
        env!("CARGO_PKG_VERSION"),
        xmip_file::linked::icons("asset/brand/icon"),
        xmip_file::linked::link,
    ) {
        panic!("{problem}");
    }
}
