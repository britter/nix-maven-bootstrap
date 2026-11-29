# JSR-346: Contexts and Dependency Injection 1.2 API (javax.enterprise).
#
# Sisu compiles against it (javax.enterprise.inject.Typed) — provided scope
# in both sisu module poms, so compile-only here. Source is the CDI spec
# project's repository at the 1.2 tag, api module (the pom's scm).
#
# Not the "zero deps" API jar the roadmap inventory assumed: the pom keeps
# javax.el-api, javax.interceptor-api and javax.inject at compile scope and
# the sources import all three (BeanManager's EL signatures,
# @InterceptorBinding/InvocationContext, @Named/@Qualifier/...) — all three
# are source-built in this repo. The released jar carries no
# Automatic-Module-Name.
#
# Divergence from the released jar: the seven doc-only package-info.java
# compile to package-info.class (the builder's -Xpkginfo:always) which the
# upstream bundle build filters out.
#
# The 1.2 tag is the release commit ([maven-release-plugin] prepare release
# 1.2); the repo also has a post-release 1.2 BRANCH (2015, "Restore code
# highlighting") — don't confuse the two, they hash differently.
{
  fetchFromGitHub,
  buildJavaPackage,
  maven-pom-hook,
  javax-el-api,
  javax-inject,
  javax-interceptor-api,
}:
buildJavaPackage (finalAttrs: {
  pname = "cdi-api";
  version = "1.2";

  src = fetchFromGitHub {
    owner = "cdi-spec";
    repo = "cdi";
    tag = finalAttrs.version;
    hash = "sha256-tncTXdEL2wL3tKSOZirWHT3TKNu0rFEYeTyLr5aZb44=";
  };

  subdir = "api";

  # Compile scope in the api pom (transitives of the weld-parent dependency
  # management flattened by hand; testng is test scope and omitted)
  compileDependencies = [
    javax-el-api
    javax-inject
    javax-interceptor-api
  ];

  nativeBuildInputs = [ maven-pom-hook ];
  mavenGroupId = "javax.enterprise";
})
