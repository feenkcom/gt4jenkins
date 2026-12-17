Class {
	#name : #JcCoreArchiveDownloadClient,
	#superclass : #ZnClient,
	#instVars : [
		'failDownload',
		'streamFixture'
	],
	#category : #'GToolkit-Jenkins-CoreAPI-Examples'
}

{ #category : #testing }
JcCoreArchiveDownloadClient >> failDownload: aBoolean [
	failDownload := aBoolean
]

{ #category : #testing }
JcCoreArchiveDownloadClient >> get [
	self assert: self streaming.
	failDownload = true ifTrue: [ self error: 'Fixture download failure' ].
	streamFixture
		ifNil: [ response := ZnResponse ok: (ZnEntity bytes: #[80 75 3 4]) ]
		ifNotNil: [ connection := streamFixture.
			response := ZnResponse
					ok: (ZnStreamingEntity new
							contentType: ZnMimeType applicationOctetStream;
							contentLength: 4;
							stream: streamFixture;
							yourself) ].
	^ response entity
]

{ #category : #testing }
JcCoreArchiveDownloadClient >> streamFixture: aStream [
	streamFixture := aStream
]
