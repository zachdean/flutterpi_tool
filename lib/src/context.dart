import 'dart:async';
import 'dart:io' as io;

import 'package:flutterpi_tool/src/application_package_factory.dart';
import 'package:flutterpi_tool/src/artifacts.dart';
import 'package:flutterpi_tool/src/build_system/build_app.dart';
import 'package:flutterpi_tool/src/config.dart';
import 'package:flutterpi_tool/src/devices/device_manager.dart';
import 'package:flutterpi_tool/src/devices/flutterpi_ssh/ssh_utils.dart';
import 'package:unified_analytics/unified_analytics.dart';
import 'package:http/io_client.dart' as http;

import 'package:flutterpi_tool/src/cache.dart';
import 'package:flutterpi_tool/src/fltool/common.dart' as fl;
import 'package:flutterpi_tool/src/fltool/globals.dart' as globals;
import 'package:flutterpi_tool/src/github.dart';
import 'package:flutterpi_tool/src/more_os_utils.dart';

// ignore: implementation_imports
import 'package:flutter_tools/src/context_runner.dart' as fl;
// ignore: implementation_imports
import 'package:flutter_tools/src/git.dart' show Git;
// ignore: implementation_imports
import 'package:flutter_tools/src/native_assets.dart'
    show TestCompilerNativeAssetsBuilder;
// ignore: implementation_imports
import 'package:flutter_tools/src/pre_run_validator.dart' show PreRunValidator;
import 'package:process/process.dart' show ProcessManager;

Future<V> runInContext<V>(
  FutureOr<V> Function() fn, {
  bool verbose = false,
}) async {
  return await fl.runInContext(
    fn,
    overrides: {
      Analytics: () => const NoOpAnalytics(),
      fl.TemplateRenderer: () => const fl.MustacheTemplateRenderer(),
      fl.Cache: () => FlutterpiCache(
            hooks: globals.shutdownHooks,
            logger: globals.logger,
            fileSystem: globals.fs,
            platform: globals.platform,
            osUtils: globals.os as MoreOperatingSystemUtils,
            projectFactory: globals.projectFactory,
            processManager: globals.processManager,
            github: MyGithub.caching(
              httpClient: http.IOClient(
                globals.httpClientFactory?.call() ?? io.HttpClient(),
              ),
            ),
          ),
      fl.OperatingSystemUtils: () => MoreOperatingSystemUtils(
            fileSystem: globals.fs,
            logger: globals.logger,
            platform: globals.platform,
            processManager: globals.processManager,
          ),
      fl.Logger: () {
        final f = fl.LoggerFactory(
          outputPreferences: globals.outputPreferences,
          terminal: globals.terminal,
          stdio: globals.stdio,
        );

        return f.createLogger(
          daemon: false,
          machine: false,
          verbose: verbose,
          prefixedErrors: false,
          windows: globals.platform.isWindows,
          widgetPreviews: false,
        );
      },
      fl.Artifacts: () => CachedFlutterpiArtifacts(
            inner: fl.CachedArtifacts(
              fileSystem: globals.fs,
              platform: globals.platform,
              cache: globals.cache,
              operatingSystemUtils: globals.os,
            ),
            cache: globals.flutterpiCache,
          ),
      FlutterPiToolConfig: () => FlutterPiToolConfig(
            fs: globals.fs,
            logger: globals.logger,
            platform: globals.platform,
          ),
      fl.BuildTargets: () => const fl.BuildTargetsImpl(),
      fl.ApplicationPackageFactory: () => FlutterpiApplicationPackageFactory(),
      fl.DeviceManager: () => FlutterpiToolDeviceManager(
            logger: globals.logger,
            platform: globals.platform,
            operatingSystemUtils: globals.os as MoreOperatingSystemUtils,
            sshUtils: globals.sshUtils,
            flutterpiToolConfig: globals.flutterPiToolConfig,
          ),
      AppBuilder: () => AppBuilder(
            operatingSystemUtils: globals.moreOs,
            buildSystem: globals.buildSystem,
          ),
      SshUtils: () => SshUtils(
            processUtils: globals.processUtils,
            defaultRemote: '',
          ),
      fl.FlutterHookRunner: () => fl.FlutterHookRunnerNative(),
    },
  );
}

/// A [fl.ToolContext] that resolves every service from the zone-scoped
/// globals set up by [runInContext].
///
/// Commands may be constructed outside of [runInContext], so the services are
/// looked up lazily, when they are first used.
class GlobalsToolContext implements fl.ToolContext {
  const GlobalsToolContext();

  @override
  fl.Artifacts get artifacts => globals.artifacts!;

  @override
  fl.BotDetector get botDetector => globals.botDetector;

  @override
  fl.Cache get cache => globals.cache;

  @override
  fl.Config get config => globals.config;

  @override
  fl.CustomDevicesConfig get customDevicesConfig => globals.customDevicesConfig;

  @override
  fl.FlutterVersion get flutterVersion => globals.flutterVersion;

  @override
  fl.FileSystem get fs => globals.fs;

  @override
  Git get git => globals.git;

  @override
  fl.LocalEngineLocator get localEngineLocator => globals.localEngineLocator!;

  @override
  fl.Logger get logger => globals.logger;

  @override
  TestCompilerNativeAssetsBuilder? get nativeAssetsBuilder =>
      globals.nativeAssetsBuilder;

  @override
  fl.OperatingSystemUtils get os => globals.os;

  @override
  fl.OutputPreferences get outputPreferences => globals.outputPreferences;

  @override
  fl.PersistentToolState get persistentToolState =>
      globals.persistentToolState!;

  @override
  fl.Platform get platform => globals.platform;

  @override
  PreRunValidator get preRunValidator => globals.preRunValidator;

  @override
  fl.ProcessInfo get processInfo => globals.processInfo;

  @override
  ProcessManager get processManager => globals.processManager;

  @override
  fl.ProcessUtils get processUtils => globals.processUtils;

  @override
  fl.FlutterProjectFactory get projectFactory => globals.projectFactory;

  @override
  fl.ShutdownHooks get shutdownHooks => globals.shutdownHooks;

  @override
  fl.Signals get signals => globals.signals;

  @override
  fl.Stdio get stdio => globals.stdio;

  @override
  fl.SystemClock get systemClock => globals.systemClock;

  @override
  fl.AnsiTerminal get terminal => globals.terminal;

  @override
  fl.UserMessages get userMessages => globals.userMessages;

  @override
  fl.FileSystemUtils get fileSystemUtils => globals.fsUtils;
}
