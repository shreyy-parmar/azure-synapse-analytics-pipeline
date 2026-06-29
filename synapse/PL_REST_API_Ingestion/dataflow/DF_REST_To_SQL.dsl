parameters{
	target_file as string ("posts"),
	target_table as string ("Gold_Social_Posts")
}
source(useSchema: false,
	allowSchemaDrift: true,
	validateSchema: false,
	ignoreNoFilesFound: false,
	format: 'json',
	fileSystem: 'raw',
	folderPath: (concat('rest_api/', $target_file)),
	fileName: (concat($target_file, '.json')),
	documentForm: 'documentPerLine') ~> SourceADLSJSON
SourceADLSJSON sink(allowSchemaDrift: true,
	validateSchema: false,
	input(
		userId as integer,
		id as integer,
		title as string,
		body as string
	),
	format: 'table',
	store: 'sqlserver',
	schemaName: 'dbo',
	tableName: ($target_table),
	insertable: true,
	updateable: false,
	deletable: false,
	upsertable: false,
	truncate: true,
	stagingSchemaName: '',
	skipDuplicateMapInputs: true,
	skipDuplicateMapOutputs: true,
	errorHandlingOption: 'stopOnFirstError') ~> sinkToSQL