### Changed

- The spec that stops a page loading another workspace's record now watches every model a workspace owns, not only projects. If it fails on a load of your own, go through the workspace (`@workspace.things.find(...)`), or add the line to its `reviewed` list with a reason.
