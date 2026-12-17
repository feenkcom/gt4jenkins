Class {
	#name : #JcCoreChecksRunnerExamples,
	#superclass : #Object,
	#category : #'GToolkit-Jenkins-CoreAPI-Examples'
}

{ #category : #examples }
JcCoreChecksRunnerExamples >> isolatedDirectories [
	<gtExample>
	| first second third |
	first := self metadataRun.
	second := self metadataRun.
	second client baseUrl: 'https://other.example/ci'.
	third := self metadataRun.
	self
		assert: first checksExtractionDirectory ~= second checksExtractionDirectory.
	self
		assert: first checksExtractionDirectory parent parent
				~= second checksExtractionDirectory parent parent.
	self assert: first checksExtractionDirectory ~= third checksExtractionDirectory.
	^ {first.
		second.
		third}
]

{ #category : #examples }
JcCoreChecksRunnerExamples >> metadataRun [
	<gtExample>
	| run paths |
	run := JcCoreRunDownloadExamples new archiveRun.
	paths := #('artifacts/linux/gt-examples/rlChecksRunner-1.ston' 'artifacts/linux/gt-examples/rlChecksRunner-2.ston' 'artifacts/mac/gt-examples/rlChecksRunner-1.ston' 'artifacts/linux/gt-examples/other.ston').
	run
		instVarNamed: 'artifacts'
		put: (paths
				collect: [ :path | 
					JcCoreArtifact
						run: run
						rawData: (Dictionary new
								at: 'relativePath' put: path;
								at: 'fileName' put: (path findTokens: '/') last;
								yourself) ]).
	self assert: run checksRunners size equals: 3.
	self assert: (run instVarNamed: 'checksArchive') isNil.
	self assert: (run instVarNamed: 'checksExtractionDirectory') isNil.
	^ run
]

{ #category : #examples }
JcCoreChecksRunnerExamples >> preparedSnapshot [
	<gtExample>
	| run archive file snapshot prepared loaded |
	run := self metadataRun.
	archive := ZipArchive new.
	archive
		addString: 'GtRlChecksRunner{#workers:OrderedCollection[]}'
		as: 'archive/artifacts/linux/gt-examples/rlChecksRunner-1.ston'.
	archive
		addString: 'worker fixture'
		as: 'archive/artifacts/linux/gt-examples/workerLogs/worker/stdout.log'.
	archive
		addString: 'unselected'
		as: 'archive/artifacts/linux/gt-examples/rlChecksRunner-2.ston'.
	file := FileSystem memory root / 'fixture.zip'.
	[ file binaryWriteStreamDo: [ :stream | archive writeTo: stream ] ]
		ensure: [ archive close ].
	run checksArchive: file.
	snapshot := run checksRunners first.
	prepared := snapshot prepare.
	self assert: snapshot prepare equals: prepared.
	self assert: run checksArchive == file.
	self
		assert: (prepared parent / 'workerLogs' / 'worker' / 'stdout.log') contents
		equals: 'worker fixture'.
	self assert: (prepared parent / 'rlChecksRunner-2.ston') exists equals: false.
	loaded := snapshot runner.
	self assert: snapshot runner == loaded.
	self
		assert: loaded artifactsDirectory fullName
		equals: prepared parent fullName.
	^ snapshot
]

{ #category : #examples }
JcCoreChecksRunnerExamples >> rejectUnsafePaths [
	<gtExample>
	| snapshot failure |
	snapshot := self metadataRun checksRunners first.
	#('/absolute' 'archive/../escape' 'archive/./escape' 'C:/escape')
		do: [ :path | 
			failure := nil.
			[ snapshot validateMemberPath: path ]
				on: Error
				do: [ :error | failure := error ].
			self assert: failure isNotNil ].
	^ snapshot
]
