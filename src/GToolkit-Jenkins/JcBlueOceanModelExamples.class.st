"
I show the Blue Ocean model elements reading the JSON answered by Jenkins. The JSON is read with NeoJSONReader, as JcJenkinsClient reads it, so its keys are Strings.
"
Class {
	#name : #JcBlueOceanModelExamples,
	#superclass : #Object,
	#category : #'GToolkit-Jenkins-Examples'
}

{ #category : #examples }
JcBlueOceanModelExamples >> artifact [
	<gtExample>
	<return: #JcArtifact>
	| artifact |
	artifact := JcModelBuilder new
			modelFrom: (NeoJSONReader
					fromString: '{"_class":"io.jenkins.blueocean.service.embedded.rest.ArtifactImpl","name":"PharoDebug.log","path":"logs/PharoDebug.log","url":"/job/p/3/artifact/logs/PharoDebug.log","downloadable":true,"size":12}').
	self assert: artifact name equals: 'PharoDebug.log'.
	self assert: artifact path equals: 'logs/PharoDebug.log'.
	self assert: artifact url equals: '/job/p/3/artifact/logs/PharoDebug.log'.
	self assert: artifact downloadable.
	self assert: artifact isPharoDebugLog.
	^ artifact
]

{ #category : #examples }
JcBlueOceanModelExamples >> pipelineRun [
	<gtExample>
	<return: #JcPipelineRun>
	| run |
	run := JcModelBuilder new
			modelFrom: (NeoJSONReader
					fromString: '{"_class":"io.jenkins.blueocean.rest.impl.pipeline.PipelineRunImpl","id":"3","state":"FINISHED","result":"SUCCESS","_links":{"self":{"href":"/blue/rest/organizations/jenkins/pipelines/p/runs/3/"},"artifacts":{"href":"/blue/rest/organizations/jenkins/pipelines/p/runs/3/artifacts/"}}}').
	self assert: run artifactsUrl equals: '/blue/rest/organizations/jenkins/pipelines/p/runs/3/artifacts/'.
	^ run
]

{ #category : #examples }
JcBlueOceanModelExamples >> testCase [
	<gtExample>
	<return: #JcBlueJUnitStageTestCase>
	| testCase |
	testCase := JcModelBuilder new
			modelFrom: (NeoJSONReader
					fromString: '{"className":"GToolkit.Examples.GtExampleTest","name":"testFoo","duration":0.25,"status":"PASSED"}')
			className: 'IoJenkinsBlueoceanServiceEmbeddedRestJunit.BlueJUnitStageTestCase'.
	self assert: testCase shortClassName equals: 'GtExampleTest'.
	self assert: testCase duration equals: 0.25.
	^ testCase
]

{ #category : #examples }
JcBlueOceanModelExamples >> testResult [
	<gtExample>
	<return: #JcBlueJUnitStageTestResult>
	| testResult |
	testResult := JcModelBuilder new
			modelFrom: (NeoJSONReader fromString: '{"duration":1.5,"cases":[],"status":"PASSED"}')
			className: 'IoJenkinsBlueoceanServiceEmbeddedRestJunit.BlueJUnitStageTestResult'.
	self assert: testResult duration equals: 1.5.
	^ testResult
]
