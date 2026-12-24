{
  domain = "home.arpa";
  tailnetDomain = "ts.home.arpa";

  tailnet = {
    framework = "100.83.43.115";
    m4 = "100.77.207.57";
    rpi4-1 = "100.99.159.110";
    rpi4-2 = "100.78.182.5";
    x1c6 = "100.111.137.125";
  };

  wan = {
    address = "192.168.100.254";
    prefixLength = 24;
    gateway = "192.168.100.1";
  };

  lan = {
    network = "192.168.88.0";
    prefixLength = 24;
    gateway = "192.168.88.1";
    pool = {
      start = "192.168.88.10";
      end = "192.168.88.254";
    };
  };

  hosts = {
    rpi4-1 = {
      interface = "end0";
      address = "192.168.88.2";
      services = {
        beszel = 8090;
      };
    };
    rpi4-2 = {
      interface = "end0";
      address = "192.168.88.3";
      services = {
        jellyfin = 8096;
        audiobookshelf = 8000;
      };
    };
  };
}
