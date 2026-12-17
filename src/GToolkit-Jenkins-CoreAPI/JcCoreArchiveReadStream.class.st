Class {
	#name : #JcCoreArchiveReadStream,
	#superclass : #ReadStream,
	#instVars : [
		'failAfterRead',
		'hasRead',
		'wasClosed'
	],
	#category : #'GToolkit-Jenkins-CoreAPI-Examples'
}

{ #category : #testing }
JcCoreArchiveReadStream >> close [
	wasClosed := true.
	super close
]

{ #category : #testing }
JcCoreArchiveReadStream >> failAfterRead: aBoolean [
	failAfterRead := aBoolean
]

{ #category : #testing }
JcCoreArchiveReadStream >> readInto: aBuffer startingAt: start count: count [
	(failAfterRead = true and: [ hasRead = true ])
		ifTrue: [ self error: 'Fixture mid-copy failure' ].
	hasRead := true.
	^ super
		readInto: aBuffer
		startingAt: start
		count: (count min: 2)
]

{ #category : #testing }
JcCoreArchiveReadStream >> wasClosed [
	^ wasClosed = true
]
