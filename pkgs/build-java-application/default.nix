# Application builder on top of buildJavaPackage (pkgs/build-java-package):
# packs the jar like any Java package and wraps a `java` invocation of the
# entrypoint class against it, installed as $out/bin/<pname>. Takes every
# buildJavaPackage attribute, plus:
#
#   mainClass            the application's entrypoint class (FQCN), passed to
#                        the wrapper as the class to run (required)
#
# The wrapper's classpath is the built jar followed by the package's
# transitive runtime closure (passthru.runtimeClasspath). An application that
# packs no jar of its own (dontBuild, the reactor-assembly case) wraps the
# runtime closure alone — shape it with exclusions (see build-java-package),
# e.g. a CLI whose closure must drop a version conflict.
{
  lib,
  jdk,
  makeWrapper,
  buildJavaPackage,
}:
userArgs:
buildJavaPackage (
  finalAttrs:
  let
    args = if lib.isFunction userArgs then userArgs finalAttrs else userArgs;

    mainClass =
      args.mainClass
        or (throw "buildJavaApplication: mainClass is required (the entrypoint class the wrapper runs)");

    # The built jar is on the wrapper's classpath only when the derivation
    # packs one; dontBuild applications run from the runtime closure alone.
    classpath =
      if args.dontBuild or false then
        lib.makeClasspath finalAttrs.passthru.runtimeClasspath
      else
        "$out/share/java/${finalAttrs.jarName}:${lib.makeClasspath finalAttrs.passthru.runtimeClasspath}";
  in
  builtins.removeAttrs args [
    "mainClass"
  ]
  // {
    nativeBuildInputs = [ makeWrapper ] ++ (args.nativeBuildInputs or [ ]);

    postInstall = (args.postInstall or "") + ''
      mkdir -p $out/bin

      makeWrapper ${jdk}/bin/java $out/bin/${finalAttrs.pname} \
        --add-flags "-cp" \
        --add-flags "${classpath}" \
        --add-flags "${mainClass}"
    '';
  }
)
