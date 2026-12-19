[
	StdIOWriteStream stdout nextPutAll: 'Hello from ', SystemVersion current versionString; newLine.
	Smalltalk quitPrimitive: 0 ] fork
