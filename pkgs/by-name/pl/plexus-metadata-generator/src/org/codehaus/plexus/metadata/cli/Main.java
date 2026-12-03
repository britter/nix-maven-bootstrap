package org.codehaus.plexus.metadata.cli;

import java.io.File;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import org.codehaus.plexus.DefaultContainerConfiguration;
import org.codehaus.plexus.DefaultPlexusContainer;
import org.codehaus.plexus.PlexusConstants;
import org.codehaus.plexus.metadata.MetadataGenerationRequest;
import org.codehaus.plexus.metadata.MetadataGenerator;

/**
 * CLI front end for the Plexus component metadata generator, mirroring the
 * parameters of the {@code generate-metadata} mojo
 * (org.codehaus.plexus.maven.plugin.PlexusDescriptorMojo) so a build tool can
 * run the generator as a program where the Maven mojo cannot run.
 */
public final class Main {
    private Main() {}

    public static void main(String[] args) {
        try {
            run(args);
        } catch (Exception e) {
            System.err.println("plexus-metadata-generator: " + e.getMessage());
            e.printStackTrace();
            System.exit(1);
        }
    }

    private static void run(String[] args) throws Exception {
        File classesDirectory = null;
        File outputFile = null;
        File staticMetadataDirectory = null;
        File intermediaryMetadata = null;
        String sourceEncoding = null;
        List<String> extractors = null;
        List<String> classpath = new ArrayList<>();
        List<String> sourceDirectories = new ArrayList<>();

        for (int i = 0; i < args.length; i++) {
            String arg = args[i];
            if (arg.equals("--classes")) {
                classesDirectory = new File(next(args, ++i, arg));
            } else if (arg.equals("--output")) {
                outputFile = new File(next(args, ++i, arg));
            } else if (arg.equals("--static-descriptors")) {
                staticMetadataDirectory = new File(next(args, ++i, arg));
            } else if (arg.equals("--intermediary")) {
                intermediaryMetadata = new File(next(args, ++i, arg));
            } else if (arg.equals("--encoding")) {
                sourceEncoding = next(args, ++i, arg);
            } else if (arg.equals("--extractors")) {
                extractors = Arrays.asList(next(args, ++i, arg).split(","));
            } else if (arg.equals("--classpath")) {
                classpath.addAll(Arrays.asList(next(args, ++i, arg).split(":")));
            } else if (arg.equals("--source-dir")) {
                sourceDirectories.add(next(args, ++i, arg));
            } else {
                throw new IllegalArgumentException("unknown argument: " + arg);
            }
        }

        if (classesDirectory == null) {
            throw new IllegalArgumentException("--classes is required");
        }
        if (outputFile == null) {
            throw new IllegalArgumentException("--output is required");
        }

        MetadataGenerationRequest request = new MetadataGenerationRequest();
        request.classpath = classpath;
        request.classesDirectory = classesDirectory;
        request.sourceDirectories = sourceDirectories;
        request.sourceEncoding = sourceEncoding;
        request.componentDescriptorDirectory = staticMetadataDirectory;
        request.intermediaryFile = intermediaryMetadata;
        request.outputFile = outputFile;
        request.extractors = extractors;

        // full classpath scan: the generator components wire from their Plexus
        // annotations (the mojo relies on the bootstrapped Maven container's
        // wiring instead)
        DefaultContainerConfiguration configuration = new DefaultContainerConfiguration();
        configuration.setClassPathScanning(PlexusConstants.SCANNING_ON);

        DefaultPlexusContainer container = new DefaultPlexusContainer(configuration);
        try {
            MetadataGenerator generator = container.lookup(MetadataGenerator.class);
            generator.generateDescriptor(request);
        } finally {
            container.dispose();
        }
    }

    private static String next(String[] args, int index, String option) {
        if (index >= args.length) {
            throw new IllegalArgumentException(option + " needs a value");
        }
        return args[index];
    }
}
