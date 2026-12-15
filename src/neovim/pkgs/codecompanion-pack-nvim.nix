{
  lib,
  vimUtils,
  fetchFromGitHub,
}:
(vimUtils.buildVimPlugin {
  pname = "codecompanion-nvim";
  version = "v20.6.0";

  src = fetchFromGitHub {
    owner = "olimorris";
    repo = "codecompanion.nvim";
    rev = "v20.6.0";
    hash = "sha256-hB86aPFbKRnE6zyjB7De2lKWlJqzuOR1pM8Re0M+Iq0=";
  };

  meta = {
    description = "✨ AI Coding, Vim Styl";
    homepage = "https://github.com/olimorris/codecompanion.nvim";
    license = lib.licenses.cc0;
  };
}).overrideAttrs (oldAttrs: {
  doCheck = false;
})
