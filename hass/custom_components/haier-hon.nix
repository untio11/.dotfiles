{
  pkgs,
}:
let
  python3Packages = pkgs.home-assistant.python3Packages;

  pyhon-revived = python3Packages.buildPythonPackage rec {
    pname = "pyhon-revived";
    version = "0.22.0";
    pyproject = true;

    src = pkgs.fetchFromGitHub {
      owner = "mmalolepszy";
      repo = "pyhon-revived";
      tag = "v${version}";
      hash = "sha256-NOMxFB8XgIsEz7N0bW/s86zWyKhUjfO6i9bKohlyI/I=";
    };

    build-system = with python3Packages; [
      setuptools
    ];

    dependencies = with python3Packages; [
      aiohttp
      yarl
      awsiotsdk
    ];

    nativeCheckInputs = with python3Packages; [
      pytestCheckHook
      pytest-asyncio
    ];

    pythonImportsCheck = [ "pyhon" ];

    meta = {
      description = "Control Haier hOn devices with Python";
      homepage = "https://github.com/mmalolepszy/pyhon-revived";
      license = pkgs.lib.licenses.mit;
    };
  };
in
pkgs.buildHomeAssistantComponent rec {
  owner = "mmalolepszy";
  domain = "hon";
  version = "0.22.0";

  src = pkgs.fetchFromGitHub {
    inherit owner;
    repo = "hon-revived";
    tag = "v${version}";
    hash = "sha256-nMqHEZILJQKznPVchhAVBhIMIaRxzUK6dgAf6L1HpLs=";
  };

  dependencies = [
    pyhon-revived
    python3Packages.awscrt
  ];

  meta = {
    description = "Home Assistant integration for Haier's hOn app (revived fork)";
    homepage = "https://github.com/mmalolepszy/hon-revived";
    changelog = "https://github.com/mmalolepszy/hon-revived/releases/tag/v${version}";
    license = pkgs.lib.licenses.mit;
  };
}
