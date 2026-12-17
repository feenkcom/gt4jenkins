Class {
	#name : #JcCoreRunDownloadExamples,
	#superclass : #Object,
	#category : #'GToolkit-Jenkins-CoreAPI-Examples'
}

{ #category : #examples }
JcCoreRunDownloadExamples >> archiveRun [
	<gtExample>
	| client |
	client := JcCoreClient new.
	client baseUrl: 'https://jenkins.example/ci/'.
	client instVarNamed: 'httpClient' put: JcCoreArchiveDownloadClient new.
	^ JcCoreRun
		client: client
		jobNames: #('a b' 'feature/x')
		rawData: (Dictionary new
				at: 'number' put: 7;
				yourself)
]

{ #category : #examples }
JcCoreRunDownloadExamples >> downloadArchive [
	<gtExample>
	| run target transport |
	run := self archiveRun.
	transport := run client instVarNamed: 'httpClient'.
	target := run downloadArtifactsTo: FileSystem memory root.
	self assert: target basename equals: 'a-b-feature-x-7-artifacts.zip'.
	self
		assert: (target binaryReadStreamDo: [ :stream | stream contents ])
		equals: #[80 75 3 4].
	self assert: transport streaming equals: false.
	self
		assert: transport request uri asString
		equals: 'https://jenkins.example:443/ci/job/a%20b/job/feature%2Fx/7/artifact/*zip*/archive.zip'.
	^ target
]

{ #category : #examples }
JcCoreRunDownloadExamples >> failedDownloadRestoresStreaming [
	<gtExample>
	| run transport directory failure |
	run := self archiveRun.
	transport := run client instVarNamed: 'httpClient'.
	transport failDownload: true.
	directory := FileSystem memory root.
	[ run downloadArtifactsTo: directory ]
		on: Error
		do: [ :error | failure := error ].
	self assert: failure isNotNil.
	self assert: failure messageText equals: 'Fixture download failure'.
	self assert: transport streaming equals: false.
	self assert: directory children isEmpty.
	^ run
]

{ #category : #examples }
JcCoreRunDownloadExamples >> midCopyFailureClosesConnection [
	<gtExample>
	| run transport stream directory failure |
	run := self archiveRun.
	transport := run client instVarNamed: 'httpClient'.
	stream := JcCoreArchiveReadStream on: #[80 75 3 4].
	stream failAfterRead: true.
	transport streamFixture: stream.
	directory := FileSystem memory root.
	[ run downloadArtifactsTo: directory ]
		on: Error
		do: [ :error | failure := error ].
	self assert: failure isNotNil.
	self assert: failure messageText equals: 'Fixture mid-copy failure'.
	self assert: stream wasClosed.
	self assert: transport connection isNil.
	self assert: transport streaming equals: false.
	self
		assert: (directory children first binaryReadStreamDo: [ :input | input contents ])
		equals: #[80 75].
	^ directory
]

{ #category : #examples }
JcCoreRunDownloadExamples >> repeatedDownloadPreservesExistingArchive [
	<gtExample>
	| run directory first second transport |
	run := self archiveRun.
	directory := FileSystem memory root.
	transport := run client instVarNamed: 'httpClient'.
	transport streaming: true.
	first := run downloadArtifactsTo: directory.
	second := run downloadArtifactsTo: directory.
	self assert: first ~= second.
	self
		assert: (first binaryReadStreamDo: [ :stream | stream contents ])
		equals: (second binaryReadStreamDo: [ :stream | stream contents ]).
	self assert: transport streaming.
	^ directory
]

{ #category : #examples }
JcCoreRunDownloadExamples >> streamingDownload [
	<gtExample>
	| run transport stream file |
	run := self archiveRun.
	transport := run client instVarNamed: 'httpClient'.
	stream := JcCoreArchiveReadStream on: #[80 75 3 4].
	transport streamFixture: stream.
	file := run downloadArtifactsTo: FileSystem memory root.
	self
		assert: (file binaryReadStreamDo: [ :input | input contents ])
		equals: #[80 75 3 4].
	self assert: stream wasClosed.
	self assert: transport streaming equals: false.
	^ file
]
