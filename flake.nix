{
  description = "Reference example of EmergentMind's nix-secrets flake.";

  outputs =
    { ... }:
    {
      octocat = {
        # Define variables for sensitive information that doesn't need to be encrypted by sops
        # These will be accessible in nix-config as inputs.nix-secrets.<variable>
        userFullName = "Mona Lisa";
        userPreferredName = "Mona Lisa";
        userFirstName = "Mona";
        userLastName = "Lisa";

        email = {
          gitHub = "583231+octocat@users.noreply.github.com";
          personal = "mona.lisa@example.com";
          private = "mona.lisa@example.com";
          work = "mona.lisa@github.com";
        };
      };
    };
}
