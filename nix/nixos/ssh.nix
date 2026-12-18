{ lib, ... }:
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };

  users.users.kstone.openssh.authorizedKeys.keys = [
    "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQD7v1dnFV5oR1aI5T9RAIWRg9jQlSHoCfkOqvBH3lC/v255NNeWymZur0usGhbSMR5VglgtuMReLlN+oV2nQaLvu3Q0zz5S32cFXnCYlaEmTpPLNtMNEclWY7rWbJXAZ2+xBVYfBxzznF7UG1VnIlAPwz7GdYLiqkhwTs9n+3FtlxZl1d9C20l7c2xFOXuUzhq4BOAa9Gj0xYCd4/mY/aYK8LJzDjAeG0o31YWNuiAsXQBK/nnCtOwGE8ruWFeYlNAGnvRx7caXuKxv13ML7rb90i5/MmceXPKo7GwGq50VkU0sL2N2pAb7HeZaZnasVhgxxfsiHoCNjC2BztEBZBenai0WZiFhAAPWuJdoPpv90C2b9R45VE8MkmfXV/2N0eF/XDoYPfwjBU47JBkLeyfnQZ5tSXUI7WFhbyPIChlerXfMvzbFyG5s/UJEm6ZZDmIqDaOkXtsRZPNkpcELjvpvOrP6OiNG1HwkPlnJupfaqMQygw9zsczJB1tvssOeZlYMf3kjH+1/mSNSSn0Ekcxzxj8Ejgjj8dxkF/Xlv5AJ6C3jMI/q/0eqcnq+10/wwIGFi/QDeGP9qaO+SmhmxiU0QS/PwZVa4gm7q6Hd6r3NE+gxaoO4W8K0AyoY+jMOqT1ueui62z/G1NTB9/JLNv5vtQhheif2ZKPZ1wCESCJJ4w== kstone@MacBook-Pro.home.kevinastone.com"
  ];
}
