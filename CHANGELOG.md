# Changelog
All notable GA release changes to this project will be documented in this file.

The format is based on [Keep a Changelog](http://keepachangelog.com/en/1.0.0/)
and this project adheres to [Semantic Versioning](http://semver.org/spec/v2.0.0.html).

## v2.1.3 (released@ 15-04-2019)
**Fix**
* Added login methods with registration timeout and device token.
* Removed white spaces from SIP URI.

## v2.1.2 (released@ 07-02-2019)
**Fix**
* Fixed the version.

## v2.1.1 (released@ 07-02-2019)
**Fix**
* Improvement in Call switching.
* Improvement in change of network.
* Enhancement in Hold and Unhold.
* Better error handling.
* Detailed Logging for better debugging.
* New Method for PlivoEndpoint.h when registration to an endpoint fails.
* New Method for PlivoOutgoing.h when calling SIP URI with extra headers.
* Fixed 180 ringing issue.
* Added PJSIP 2.7.2
* Fixed Cancel issue in PJSIP 2.7.2 by adding the patch.
* Fixed onLoginFailed Function not being called when login fails.
