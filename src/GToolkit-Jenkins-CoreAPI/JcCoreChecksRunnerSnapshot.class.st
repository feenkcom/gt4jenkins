Class {
	#name : #JcCoreChecksRunnerSnapshot,
	#superclass : #Object,
	#instVars : [
		'run',
		'artifact',
		'preparedFile',
		'runner'
	],
	#category : #'GToolkit-Jenkins-CoreAPI'
}

{ #category : #'gt extensions' }
JcCoreChecksRunnerSnapshot >> gtInspectRunnerActionFor: anAction [
	<gtAction>
	^ anAction button
		icon: BrGlamorousVectorIcons inspect;
		tooltip: 'Inspect runner';
		action: [ :button | button phlow spawnObject: self runner ]
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> name [
	^ artifact name
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> path [
	^ artifact path
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> platformName [
	^ artifact platformName
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> prepare [
	| archive entryName logsPrefix selected directory target |
	preparedFile ifNotNil: [ preparedFile exists ifTrue: [ ^ preparedFile ] ].
	entryName := 'archive/' , self path.
	logsPrefix := (entryName copyUpToLast: $/) , '/workerLogs/'.
	archive := ZipArchive new.
	[ archive readFrom: run checksArchive.
	selected := archive members
			select: [ :member | member fileName = entryName or: [ member fileName beginsWith: logsPrefix ] ].
	(selected anySatisfy: [ :member | member fileName = entryName ])
		ifFalse: [ self error: 'Checks runner snapshot is missing from archive' ].
	selected do: [ :member | self validateMemberPath: member fileName ].
	directory := run checksExtractionDirectory / UUID new asString.
	selected
		do: [ :member | 
			target := (member fileName findTokens: '/')
					inject: directory
					into: [ :parent :segment | parent / segment ].
			member isDirectory
				ifTrue: [ target ensureCreateDirectory ]
				ifFalse: [ target parent ensureCreateDirectory.
					target binaryWriteStreamDo: [ :stream | member extractTo: stream ] ] ].
	preparedFile := (entryName findTokens: '/')
			inject: directory
			into: [ :parent :segment | parent / segment ] ] ensure: [ archive close ].
	^ preparedFile
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> run: aRun artifact: anArtifact [
	run := aRun.
	artifact := anArtifact
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> runner [
	^ runner ifNil: [ runner := GtRlChecksRunner fromArtifactsFile: self prepare ]
]

{ #category : #'checks runners' }
JcCoreChecksRunnerSnapshot >> validateMemberPath: aString [
	((aString beginsWith: '/')
		or: [ (aString includes: $\)
				or: [ (aString includes: $:)
						or: [ (aString findTokens: '/')
								anySatisfy: [ :segment | segment = '..' or: [ segment = '.' ] ] ] ] ])
		ifTrue: [ self error: 'Unsafe checks runner archive path' ]
]
