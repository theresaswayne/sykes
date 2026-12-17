//@File(label = "Input directory", style = "directory") inputDir
//@File(label = "Output directory", style = "directory") outputDir
//@String (label = "File suffix", value = ".tif") fileSuffix
// @Integer(label = "Channel to count spots:", value = 2) countChannel
// @Integer(label = "Prominence for Find Maxima function:", value = 1000) prom

// Fiji script to identify punctate objects using Find Maxima 
// Uses one channel of a multichannel stack
// Finds maxima in each slice of the stack
// Output: 
//		--one ROI set per stack (each ROI is a composite point selection representing objects in one slice)
//		--one Results table per stack (each row is the XY location of one point) 

//  -------- Suggested text for acknowledgement by core facility users -----------
//   "These studies used the Confocal and Specialized Microscopy Shared Resource 
//   of the Herbert Irving Comprehensive Cancer Center at Columbia University, 
//   funded in part through the NIH/NCI Cancer Center Support Grant P30CA013696."


// ---- Setup ----


while (nImages>0) { // close all open images
	selectImage(nImages);
	close();
}
run("Collect Garbage"); // helps to clear memory
print("\\Clear"); // clear Log window
startTime = getTime(); // keep track of time
setBatchMode(true); // faster performance 
run("Bio-Formats Macro Extensions"); // support native microscope files

run("Clear Results");
roiManager("reset");
run("Set Measurements...", "centroid stack display redirect=None decimal=2");

// ---- Run ----

print("Processing ",fileSuffix,"images in folder", inputDir,"using channel",countChannel,"and maxima prominence",prom);

// call the processFolder function, including the parameters collected at the beginning of the script
// returns the number of files processed 
n = processFolder(inputDir, outputDir, fileSuffix, countChannel, prom);

// clean up
while (nImages > 0) { // close all open images
	selectImage(nImages);
	close(); 
}
setBatchMode(false);

// report processing time
time = getTime();
elapsedTime = (time - startTime)/1000;
print("Processed",n,"images in ", elapsedTime , " sec");

// save log
selectWindow("Log");
saveAs("text", outputDir + File.separator + "Batch_Log.txt");

// ---- Functions ----

function processFolder(input, output, suffix, chan, prom) {
	// this function searches for files matching the criteria and sends them to the processFile function

	filenum = 0;
	print("Processing folder", input);
	// scan folder tree to find files with correct suffix
	list = getFileList(input);
	list = Array.sort(list);
	for (i = 0; i < list.length; i++) {
		if(File.isDirectory(input + File.separator + list[i])) {
			processFolder(input + File.separator + list[i], output, suffix, chan, prom); // handles nested folders
		}
		if(endsWith(list[i], suffix)) {
			filenum = filenum + 1;
			processFile(input, output, list[i], filenum, chan, prom); // passes the filename and parameters to the processFile function
		}
	}
	return filenum;
} // end of processFolder function

function processFile(inputFolder, outputFolder, fileName, fileNumber, channel, prominence) {
	// this function processes a single image
	
	path = inputFolder + File.separator + fileName;

	// determine the name of the file without extension -- support ome tiff
    if(endsWith(fileName, ".ome.tiff")){
	    //basename_temp = File.getNameWithoutExtension(fileName);
	    //basename = File.getNameWithoutExtension(basename_temp);
	   	dotIndex_temp = lastIndexOf(fileName, ".");
	   	basename_temp = substring(fileName, 0, dotIndex_temp);
	    dotIndex = lastIndexOf(basename_temp, ".");
	   	basename = substring(basename_temp, 0, dotIndex);
	    extension = ".ome.tiff";
    }
    else{
		dotIndex = lastIndexOf(fileName, ".");
	    //basename = File.getNameWithoutExtension(fileName);
	    basename = substring(fileName, 0, dotIndex);
		extension = substring(fileName, dotIndex);
    }

	print("Processing image",fileNumber," at path" ,path, "with basename",basename, "and extension",extension );	
	
	// open the file
	run("Bio-Formats", "open=&path");

	title = getTitle();
	Stack.getDimensions(width, height, ch, slices, frames);
	print("The stack", basename,"has", slices, "slices and",frames,"frames");
	// check for slices/frames being mixed up
	if (frames == 1 && slices != 1) {
		Stack.setDimensions(ch, frames, slices);
	}
	Stack.getDimensions(width, height, ch, slices, frames);
	print("The stack", basename,"now has", slices, "slices and",frames,"frames");
	
	dupName = basename+"c"+chan; 
	run("Duplicate...", "title="+dupName+" duplicate channels="+channel);
	selectWindow(title);
	close();
	
	resultsCount = nResults;
	
	// loop through stack frames
	for (j = 1; j <= frames; j++) {
		oldResultsCount = nResults;
		print("Starting with", oldResultsCount, "points before measuring frame",j);
		selectWindow(dupName);
		Stack.setFrame(j);
		run("Find Maxima...", "prominence="+prom+" output=[Point Selection]");
		roiManager("Add");
		roiCount = roiManager("count");
		roiManager("select", roiCount-1); // last ROI because the indices start at 0; need to select this otherwise you get all
		roiManager("Measure");
		newResultsCount = nResults;
		addedResults = newResultsCount - oldResultsCount;
		print("Added", addedResults, "points");
		roiManager("deselect");
		run("Select None");
	}

	// save ROIs and results
	roiCount = roiManager("count");
	print("Saving results and", roiCount, "ROIs");
	roiManager("save", outputDir+File.separator+basename + "_points.zip");
	saveAs("results",outputDir+File.separator+basename+"_Results.csv");
	
	run("Clear Results");
	close("*");
	roiManager("reset");
	
	// clean up
	while (nImages > 0) { // close all open images
		selectImage(nImages);
		close(); 
		}
	run("Collect Garbage"); // helps to clear memory
} // end of processFile function


