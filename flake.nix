{
  description = "Claude skills: decompose-project and create-service — bootstrap multi-repo projects as constellations of small services linked via Nix flake inputs.";

  outputs = { self, ... }: {
    # Path to the skills directory. Consumers reference this via
    # `${inputs.decompose-project}/skills/<skill-name>/SKILL.md`.
    skills = self + "/skills";
  };
}
