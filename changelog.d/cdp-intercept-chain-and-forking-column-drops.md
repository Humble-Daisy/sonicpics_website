### Fixed

- The system-spec `cdp_intercept` helper lets requests that match no pattern reach later intercepts and continues a held request if its callback raises; the forking guide no longer says a column-drop release always follows one that stopped using the column.
