"This script runs Pharo's lint rules (Renraku: the critiques that the System Browser shows
 below the code) on the classes of this project and prints one line per finding.
 Run it from the repository root with: make lint
 The script checks BaselineOf<project> and every package whose name starts with <project>,
 where project is the baseline name. It checks the classes that these packages define, their
 methods, and the extension methods that these packages add to classes of other packages.

 The ignored dictionary below lists the findings that this project accepts on purpose, each
 with its reason. Each key is one finding line exactly as the script prints it
 ('<class or method> | <rule name>'). Ignoring one finding therefore does not hide the same
 rule on other classes or methods. The script exits with status 1 when a finding that is not
 in ignored remains.
 The rules check the code loaded in the image, not the files in src/, so run make load first."

| project testPackageReason ignored packages findings skipped out |
project := 'AWS'.
testPackageReason := 'Tests live in their service package under the Tests tag, not in a '
	, 'separate -Tests package (.claude/rules/testing.md).'.
ignored := Dictionary newFrom: {
	'BaselineOfAWS | Class not referenced'
		-> 'Metacello looks up the baseline class by name, so no code refers to it.'.
	'STS | Class not referenced'
		-> 'STS is the entry point of AWS-STS; callers create it.'.
	'CloudFront | Class not referenced'
		-> 'CloudFront is the entry point of AWS-CloudFront; callers create it.'.
	'AWSSNS | Class not referenced'
		-> 'AWSSNS is the entry point of AWS-SNS; callers create it.'.
	'SNSPlatformApplication | Class not referenced'
		-> 'Public class of AWS-SNS; callers create it.'.
	'DynamoDBCreateTable | Class not referenced'
		-> 'Public DynamoDB operation; callers create it and pass it to a table.'.
	'AWSService | #subclassResponsibility not defined'
		-> ('STS and CloudFront build their requests inside each public method instead of '
			, 'implementing createRequest:url:method:.').
	'CFModel | Method defined in all subclasses, but not in superclass'
		-> ('Both subclasses hold invalidation paths and so define addPath:; CFModel only '
			, 'writes the XML and has no paths.').
	'AWSConfig class>>#profile: | Long methods'
		-> 'The parser of ~/.aws/config and ~/.aws/credentials has no tests yet (ROADMAP.md).'.
	'AWSConfig class>>#profile: | The cyclomatic complexity is high'
		-> 'The parser of ~/.aws/config and ~/.aws/credentials has no tests yet (ROADMAP.md).'.
	'AWSConfig class>>#profile: | Temporaries may be read before written'
		-> 'The parser of ~/.aws/config and ~/.aws/credentials has no tests yet (ROADMAP.md).'.
	'AWSHttpClientStub | Variable is only assigned a single literal value'
		-> 'executed records whether execute was sent; it is nil until then.'.
	'AWSClientTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'AWSResponseTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'SignatureV4Test | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'AWSS3ConfigTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'AWSS3IntegrationTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'AWSS3RequestTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'AWSLambdaConfigTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'AWSLambdaRequestTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'DynamoDBListTablesTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'DynamoDBMapperTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'DynamoDBRawClientRequestTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'DynamoDBRawClientTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason.
	'DynamoDBTableTest | Test class not in a package with name ending with ''-Tests'' ' -> testPackageReason }.

packages := (PackageOrganizer default packages
	select: [ :each | each name beginsWith: project ]) asOrderedCollection.
packages add: (PackageOrganizer default packageNamed: 'BaselineOf' , project).

findings := OrderedCollection new.
skipped := 0.
packages do: [ :package |
	| entities |
	entities := OrderedCollection new.
	package definedClasses do: [ :class |
		entities add: class; addAll: class methods; addAll: class class methods ].
	"Extension methods: methods that the package adds to classes of other packages."
	entities addAll: package extensionMethods.
	entities do: [ :entity |
		(ReCriticEngine critiquesOf: entity) do: [ :critique |
			| line |
			line := entity printString , ' | ' , critique rule name.
			(ignored includesKey: line)
				ifTrue: [ skipped := skipped + 1 ]
				ifFalse: [ findings add: line ] ] ] ].

out := Stdio stdout.
findings do: [ :each | out nextPutAll: each; lf ].
out
	nextPutAll: findings size printString , ' finding(s). ';
	nextPutAll: skipped printString , ' more finding(s) skipped because the ignored ';
	nextPutAll: 'dictionary in scripts/lint.st lists them.';
	lf;
	flush.
Smalltalk exit: (findings isEmpty ifTrue: [ 0 ] ifFalse: [ 1 ])
